package ckan.odkn

import rego.v1

# Declarative policy descriptor read directly by ODKN's built-in DuckDB + OPA adapter
# so ODKN slices reflect the exact OPA guardrails without coupling ODKN to DuckDB.

resource_descriptors[rid] := {
	"policy_id": object.get(pol, "policy_id", rid),
	"allow_anonymous_query": object.get(pol, "allow_anonymous_query", true),
	"default_allow_download_raw": object.get(pol, "default_allow_download_raw", true),
	"has_rls": count(object.get(pol, "row_rules", [])) > 0,
	"has_cls": count(object.get(pol, "column_rules", [])) > 0,
	"column_classifications": {
		rule.column: {
			"classification": object.get(rule, "classification", "sensitive"),
			"action": rule.action,
			"strategy": object.get(rule, "strategy", null),
			"exempt_permissions": object.get(rule, "exempt_permissions", []),
		} |
		some rule in object.get(pol, "column_rules", [])
	},
	"row_guardrails": [
		{
			"id": object.get(r, "id", "rls"),
			"column": r.column,
			"op": object.get(r, "op", "="),
			"value_from_attribute": object.get(r, "value_from_attribute", null),
			"exempt_permissions": object.get(r, "exempt_permissions", []),
		} |
		some r in object.get(pol, "row_rules", [])
	],
} if {
	some rid in object.get(input, "resource_ids", [])
	pol := data.ckan.resource_policies[rid]
}

policy_descriptor := {
	"policy_engine": "open-policy-agent",
	"package_id": object.get(input, "package_id", ""),
	"package_name": object.get(input, "package_name", ""),
	"tlp": object.get(input, "tlp", "TLP:CLEAR"),
	"resources": resource_descriptors,
	"enforced_controls": {
		"anti_bypass_raw_download": true,
		"row_level_security": count([r | some r in resource_descriptors; r.has_rls]) > 0,
		"column_level_security": count([r | some r in resource_descriptors; r.has_cls]) > 0,
	},
}
