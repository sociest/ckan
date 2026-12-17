package ckan.data_access

import rego.v1

# Fetch resource-specific policy from OPA data store (mutable via OPA REST API
# PUT /v1/data/ckan/resource_policies/<resource_id> or static data.json).
resource_policy := p if {
	p := data.ckan.resource_policies[input.resource.resource_id]
} else := p if {
	p := data.ckan.resource_policies[input.resource.package_name]
} else := {
	"policy_id": "default-open",
	"allow_anonymous_query": true,
	"default_allow_download_raw": true,
	"column_rules": [],
	"row_rules": [],
}

is_sysadmin if {
	input.subject.sysadmin == true
}

subject_permissions := perms if {
	perms := {p | some p in input.subject.permissions}
} else := set()

has_any_permission(required) if {
	some req in required
	req in subject_permissions
}

# --- Column-Level Security (CLS) ---

denied_columns_set contains rule.column if {
	not is_sysadmin
	some rule in object.get(resource_policy, "column_rules", [])
	rule.action == "deny"
	exempt := object.get(rule, "exempt_permissions", [])
	not has_any_permission(exempt)
}

masked_columns_map[rule.column] := {
	"strategy": object.get(rule, "strategy", "redact"),
	"classification": object.get(rule, "classification", "sensitive"),
} if {
	not is_sysadmin
	some rule in object.get(resource_policy, "column_rules", [])
	rule.action == "mask"
	not rule.column in denied_columns_set
	exempt := object.get(rule, "exempt_permissions", [])
	not has_any_permission(exempt)
}

# --- Row-Level Security (RLS) ---

# Static literal row filter
row_filters_set contains {
	"id": object.get(rule, "id", "rls-static"),
	"column": rule.column,
	"op": object.get(rule, "op", "="),
	"value": rule.value,
} if {
	not is_sysadmin
	some rule in object.get(resource_policy, "row_rules", [])
	object.get(rule, "value_from_attribute", "") == ""
	exempt := object.get(rule, "exempt_permissions", [])
	not has_any_permission(exempt)
}

# Dynamic ABAC attribute-based row filter (attribute present)
row_filters_set contains {
	"id": object.get(rule, "id", "rls-attr"),
	"column": rule.column,
	"op": object.get(rule, "op", "="),
	"value": attr_val,
} if {
	not is_sysadmin
	some rule in object.get(resource_policy, "row_rules", [])
	attr_name := object.get(rule, "value_from_attribute", "")
	attr_name != ""
	exempt := object.get(rule, "exempt_permissions", [])
	not has_any_permission(exempt)
	attrs := object.get(input.subject, "attributes", {})
	attr_val := attrs[attr_name]
	attr_val != null
	attr_val != ""
}

# Dynamic ABAC attribute-based row filter (attribute missing -> fail-closed or fallback)
row_filters_set contains {
	"id": object.get(rule, "id", "rls-attr-missing"),
	"column": rule.column,
	"op": op_resolved,
	"value": val_resolved,
} if {
	not is_sysadmin
	some rule in object.get(resource_policy, "row_rules", [])
	attr_name := object.get(rule, "value_from_attribute", "")
	attr_name != ""
	exempt := object.get(rule, "exempt_permissions", [])
	not has_any_permission(exempt)
	attrs := object.get(input.subject, "attributes", {})
	not has_non_empty_attr(attrs, attr_name)
	fallback := object.get(rule, "default_if_missing", "__DENY__")
	op_resolved := resolve_missing_op(fallback, object.get(rule, "op", "="))
	val_resolved := resolve_missing_val(fallback)
}

has_non_empty_attr(attrs, key) if {
	v := attrs[key]
	v != null
	v != ""
}

resolve_missing_op("__DENY__", _) := "deny_all"
resolve_missing_op(fallback, orig_op) := orig_op if {
	fallback != "__DENY__"
}

resolve_missing_val("__DENY__") := null
resolve_missing_val(fallback) := fallback if {
	fallback != "__DENY__"
}

# --- Base Access & Anti-Bypass Download Guard ---

default has_data_restrictions := false

has_data_restrictions if {
	count(denied_columns_set) > 0
}

has_data_restrictions if {
	count(masked_columns_map) > 0
}

has_data_restrictions if {
	count(row_filters_set) > 0
}

allow_query if {
	is_sysadmin
} else if {
	input.resource.private == true
	input.subject.is_authenticated != true
	false
} else if {
	object.get(resource_policy, "allow_anonymous_query", true) == false
	input.subject.is_authenticated != true
	false
} else if {
	"duckdb_query" in subject_permissions
} else if {
	input.resource.private != true
	object.get(resource_policy, "allow_anonymous_query", true) == true
}

default allow_query := false

allow_download_raw if {
	is_sysadmin
} else if {
	allow_query
	not has_data_restrictions
	object.get(resource_policy, "default_allow_download_raw", true) == true
} else if {
	allow_query
	not has_data_restrictions
	"duckdb_download_raw" in subject_permissions
}

default allow_download_raw := false

allow_export_filtered if {
	is_sysadmin
} else if {
	allow_query
	"duckdb_export_filtered" in subject_permissions
} else if {
	allow_query
	object.get(resource_policy, "allow_anonymous_query", true) == true
}

default allow_export_filtered := false

effective_policy_ids := [object.get(resource_policy, "policy_id", "default-open")]

decision := {
	"allow": allow_query,
	"allow_download_raw": allow_download_raw,
	"allow_export_filtered": allow_export_filtered,
	"denied_columns": sort([c | some c in denied_columns_set]),
	"masked_columns": masked_columns_map,
	"row_filters": [f | some f in row_filters_set],
	"effective_policy_ids": effective_policy_ids,
	"has_data_restrictions": has_data_restrictions,
	"policy_source": "opa",
}
