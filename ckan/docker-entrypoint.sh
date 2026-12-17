#!/usr/bin/env bash
set -euo pipefail

ROLE="${ODKN_ROLE:-web}"
INI_PATH="${CKAN_INI:-/srv/app/ckan.ini}"

export CKAN_DEBUG="${CKAN_DEBUG:-false}"
export CKAN_SITE_ID="${CKAN_SITE_ID:-default}"
export CKAN_SITE_URL="${CKAN_SITE_URL:-https://localhost:8443}"
export CKAN_INTERNAL_URL="${CKAN_INTERNAL_URL:-http://ckan:5000}"
export CKAN_SITE_TITLE="${CKAN_SITE_TITLE:-Portal de Datos Abiertos SOCIEST}"
export CKAN_SITE_DESCRIPTION="${CKAN_SITE_DESCRIPTION:-Portal CKAN 2.11 con DuckDB + Open Policy Agent (OPA), ODKN v0.3, OpenAPI, GeoView y S3}"
export CKAN_STORAGE_PATH="${CKAN_STORAGE_PATH:-/var/lib/ckan}"
export CKAN_MAX_UPLOAD_SIZE_MB="${CKAN_MAX_UPLOAD_SIZE_MB:-100}"
export CKAN_LOCALE_DEFAULT="${CKAN_LOCALE_DEFAULT:-es}"
export CKAN_LOCALES_OFFERED="${CKAN_LOCALES_OFFERED:-es en}"

export BEAKER_SESSION_SECRET="${BEAKER_SESSION_SECRET:-${CKAN___BEAKER__SESSION__SECRET:-change-me-session-secret}}"
export APP_INSTANCE_UUID="${APP_INSTANCE_UUID:-11111111-2222-3333-4444-555555555555}"
export API_TOKEN_JWT_ENCODE_SECRET="${API_TOKEN_JWT_ENCODE_SECRET:-${CKAN___API_TOKEN__JWT__ENCODE__SECRET:-string:change-me-jwt-secret}}"
export API_TOKEN_JWT_DECODE_SECRET="${API_TOKEN_JWT_DECODE_SECRET:-${CKAN___API_TOKEN__JWT__DECODE__SECRET:-string:change-me-jwt-secret}}"

export OPA_URL="${OPA_URL:-http://opa:8181}"
export OPA_FAIL_CLOSED="${OPA_FAIL_CLOSED:-true}"
export DUCKDB_MEMORY_LIMIT="${DUCKDB_MEMORY_LIMIT:-512MB}"
export DUCKDB_THREADS="${DUCKDB_THREADS:-2}"
export DUCKDB_QUERY_TIMEOUT_S="${DUCKDB_QUERY_TIMEOUT_S:-15}"
export DUCKDB_AUTO_PARQUET="${DUCKDB_AUTO_PARQUET:-true}"

export ODKN_BASE_URI="${ODKN_BASE_URI:-${CKAN_SITE_URL}/odkn/}"
export ODKN_PORTAL_PREFIX="${ODKN_PORTAL_PREFIX:-portal}"
export ODKN_STATIC_CLEAR_DIR="${ODKN_STATIC_CLEAR_DIR:-/var/lib/ckan/odkn_static}"
export ODKN_SIGNING_KEY_PATH="${ODKN_SIGNING_KEY_PATH:-}"
export ODKN_PUBLIC_KEYS_JSON="${ODKN_PUBLIC_KEYS_JSON:-/etc/odkn-public/public_keys.json}"
export ODKN_EXTRA_PLUGINS="${ODKN_EXTRA_PLUGINS:-odkn_ingest}"
export ODKN_INGEST_ALLOW_INSECURE_HTTP="${ODKN_INGEST_ALLOW_INSECURE_HTTP:-false}"

export S3FILESTORE_ENABLED="${S3FILESTORE_ENABLED:-true}"
export S3_BUCKET_NAME="${CKANEXT__S3FILESTORE__AWS_BUCKET_NAME:-}"
export S3_REGION_NAME="${CKANEXT__S3FILESTORE__REGION_NAME:-us-east-1}"
export S3_SIGNATURE_VERSION="${CKANEXT__S3FILESTORE__SIGNATURE_VERSION:-s3v4}"
export S3_ACCESS_KEY_ID="${CKANEXT__S3FILESTORE__AWS_ACCESS_KEY_ID:-}"
export S3_SECRET_ACCESS_KEY="${CKANEXT__S3FILESTORE__AWS_SECRET_ACCESS_KEY:-}"
export S3_STORAGE_PATH="${CKANEXT__S3FILESTORE__AWS_STORAGE_PATH:-ckan}"
export S3_ACL="${CKANEXT__S3FILESTORE__ACL:-private}"
export S3_ADDRESSING_STYLE="${CKANEXT__S3FILESTORE__ADDRESSING_STYLE:-auto}"
export S3_FILESYSTEM_FALLBACK="${CKANEXT__S3FILESTORE__FILESYSTEM_DOWNLOAD_FALLBACK:-true}"
export S3_CHECK_ACCESS_ON_STARTUP="${CKANEXT__S3FILESTORE__CHECK_ACCESS_ON_STARTUP:-false}"

DEFAULT_OPENAPI_ENDPOINTS='[{"url":"/static/openapi/ckan.yaml","name":"ckan","title":{"es":"API de CKAN","en":"CKAN Action API"},"description":{"es":"Documentación interactiva OpenAPI para la API del catálogo CKAN.","en":"Interactive OpenAPI documentation for the CKAN Action API."}},{"url":"/static/openapi/duckdb.yaml","name":"duckdb","title":{"es":"API DuckDB & OPA (RLS/CLS)","en":"DuckDB & OPA DataStore API"},"description":{"es":"Consultas analíticas DuckDB sobre Parquet/CSV/S3 con políticas de filas, columnas y enmascaramiento en Open Policy Agent (OPA).","en":"Analytical DuckDB queries over Parquet/CSV/S3 with Open Policy Agent (OPA) Row/Column-Level Security."}}]'
export OPENAPI_ENDPOINTS="${OPENAPI_ENDPOINTS:-$DEFAULT_OPENAPI_ENDPOINTS}"

# Build canonical ckan.plugins list
S3_PLUGIN=""
if [ "${S3FILESTORE_ENABLED}" = "true" ] && [ -n "${S3_BUCKET_NAME}" ]; then
  S3_PLUGIN="s3filestore"
fi

if [ -n "${CKAN__PLUGINS:-}" ]; then
  export CKAN_PLUGINS_RESOLVED="${CKAN__PLUGINS}"
else
  export CKAN_PLUGINS_RESOLVED="$(echo "envvars permissions permissions_manager tables image_view text_view resource_proxy geo_view geojson_view wmts_view shp_view duckdb_datastore duckdb_view ${S3_PLUGIN} dcat dcat_json_interface fluent scheming_datasets sociest_theme openapi odkn ${ODKN_EXTRA_PLUGINS}" | tr -s ' ')"
fi

SUBST_VARS='$CKAN_DEBUG $CKAN_SITE_ID $CKAN_SITE_URL $CKAN_INTERNAL_URL $CKAN_SITE_TITLE $CKAN_SITE_DESCRIPTION $CKAN_STORAGE_PATH $CKAN_MAX_UPLOAD_SIZE_MB $CKAN_LOCALE_DEFAULT $CKAN_LOCALES_OFFERED $BEAKER_SESSION_SECRET $APP_INSTANCE_UUID $API_TOKEN_JWT_ENCODE_SECRET $API_TOKEN_JWT_DECODE_SECRET $CKAN_SQLALCHEMY_URL $CKAN_DATASTORE_WRITE_URL $CKAN_DATASTORE_READ_URL $CKAN_SOLR_URL $CKAN_REDIS_URL $CKAN_PLUGINS_RESOLVED $OPENAPI_ENDPOINTS $OPA_URL $OPA_FAIL_CLOSED $DUCKDB_MEMORY_LIMIT $DUCKDB_THREADS $DUCKDB_QUERY_TIMEOUT_S $DUCKDB_AUTO_PARQUET $S3_BUCKET_NAME $S3_REGION_NAME $S3_SIGNATURE_VERSION $S3_ACCESS_KEY_ID $S3_SECRET_ACCESS_KEY $S3_STORAGE_PATH $S3_ACL $S3_ADDRESSING_STYLE $S3_FILESYSTEM_FALLBACK $S3_CHECK_ACCESS_ON_STARTUP $ODKN_BASE_URI $ODKN_PORTAL_PREFIX $ODKN_STATIC_CLEAR_DIR $ODKN_SIGNING_KEY_PATH $ODKN_PUBLIC_KEYS_JSON $ODKN_INGEST_ALLOW_INSECURE_HTTP'

envsubst "$SUBST_VARS" < /srv/app/ckan.ini.template > "$INI_PATH"

# Append optional S3 endpoint / IAM role settings only when explicitly set
if [ -n "${CKANEXT__S3FILESTORE__HOST_NAME:-}" ]; then
  ckan config-tool "$INI_PATH" "ckanext.s3filestore.host_name = ${CKANEXT__S3FILESTORE__HOST_NAME}"
fi
if [ "${CKANEXT__S3FILESTORE__AWS_USE_AMI_ROLE:-}" = "true" ]; then
  ckan config-tool "$INI_PATH" "ckanext.s3filestore.aws_use_ami_role = true"
fi

# In dev mode, install any mounted extensions under /srv/app/src_extensions
if [ -d /srv/app/src_extensions ]; then
  for ext_dir in /srv/app/src_extensions/*/; do
    if [ -f "${ext_dir}pyproject.toml" ] || [ -f "${ext_dir}setup.py" ]; then
      echo "Installing mounted dev extension from ${ext_dir}"
      pip install --no-cache-dir --no-deps --no-build-isolation -e "${ext_dir}" >/dev/null 2>&1 || true
    fi
  done
fi

has_plugin() {
  echo " ${CKAN_PLUGINS_RESOLVED} " | grep -q " $1 "
}

if [ "$ROLE" = "worker" ]; then
  if [ -n "${ODKN_SIGNING_KEY_PATH:-}" ] && [ ! -f "$ODKN_SIGNING_KEY_PATH" ]; then
    python3 -c "
import json, os, pathlib
from ckanext.odkn.sdk import generate_ed25519_keypair
priv_pem, pub_pem, kid = generate_ed25519_keypair()
priv_path = pathlib.Path(os.environ['ODKN_SIGNING_KEY_PATH'])
priv_path.parent.mkdir(parents=True, exist_ok=True)
priv_path.write_bytes(priv_pem)
os.chmod(priv_path, 0o400)
pub_json = pathlib.Path(os.environ['ODKN_PUBLIC_KEYS_JSON'])
pub_json.parent.mkdir(parents=True, exist_ok=True)
pub_json.write_text(json.dumps({'keys': [{'kid': kid, 'public_key_pem': pub_pem.decode(), 'roles': ['concept_signer', 'bundle_maintainer', 'ops_signer', 'governance_signer'], 'not_after': None}]}, indent=2) + '\n')
"
  fi
  ckan -c "$INI_PATH" odkn doctor --role worker
  ckan -c "$INI_PATH" odkn reconcile-static || true
  exec ckan -c "$INI_PATH" odkn worker
elif [ "$ROLE" = "ingest" ]; then
  mkdir -p "${CKAN_STORAGE_PATH:-/tmp/ckan-ingest-storage}"
  ckan -c "$INI_PATH" db upgrade -p odkn_ingest
  ckan -c "$INI_PATH" odkn doctor --role ingest --skip-pip-check
  exec ckan -c "$INI_PATH" odkn ingest worker
else
  ckan -c "$INI_PATH" db init
  if has_plugin permissions; then
    ckan -c "$INI_PATH" db upgrade -p permissions
    ckan -c "$INI_PATH" permissions roles sync || true
  fi
  if has_plugin duckdb_datastore; then
    ckan -c "$INI_PATH" db upgrade -p duckdb_datastore
  fi
  if has_plugin odkn_ingest; then
    ckan -c "$INI_PATH" db upgrade -p odkn_ingest
  fi
  if has_plugin datastore; then
    ckan -c "$INI_PATH" datastore set-permissions | psql "$CKAN_DATASTORE_WRITE_URL"
  fi

  # Create default sysadmin idempotently if configured
  if [ -n "${CKAN_SYSADMIN_NAME:-}" ] && [ -n "${CKAN_SYSADMIN_PASSWORD:-}" ] && [ -n "${CKAN_SYSADMIN_EMAIL:-}" ]; then
    if ckan -c "$INI_PATH" user show "${CKAN_SYSADMIN_NAME}" 2>/dev/null | grep -q "User: None"; then
      echo "Creating sysadmin user ${CKAN_SYSADMIN_NAME}..."
      ckan -c "$INI_PATH" user add "${CKAN_SYSADMIN_NAME}" \
        email="${CKAN_SYSADMIN_EMAIL}" \
        password="${CKAN_SYSADMIN_PASSWORD}" || true
      ckan -c "$INI_PATH" sysadmin add "${CKAN_SYSADMIN_NAME}" || true
    fi
  fi

  if [ -n "${ODKN_PUBLIC_KEYS_JSON:-}" ]; then
    for _ in $(seq 1 30); do
      [ -s "$ODKN_PUBLIC_KEYS_JSON" ] && break
      sleep 1
    done
  fi
  ckan -c "$INI_PATH" odkn doctor --role web
  exec "$@"
fi
