FROM python:3.11-slim-bookworm

ARG TZ=UTC
ENV TZ=${TZ} \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_DIR=/srv/app \
    SRC_DIR=/srv/app/src \
    CKAN_INI=/srv/app/ckan.ini

RUN apt-get update && apt-get install -y --no-install-recommends \
      git \
      curl \
      wget \
      ca-certificates \
      gettext-base \
      libmagic1 \
      libpq5 \
      libxml2 \
      libxslt1.1 \
      patch \
      postgresql-client \
      tzdata \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -d /srv/app -s /bin/bash ckan && \
    mkdir -p \
      /srv/app/src \
      /srv/app/patches \
      /var/lib/ckan/odkn \
      /var/lib/ckan/odkn_static \
      /var/lib/ckan/resources \
      /var/lib/ckan/duckdb_parquet \
      /tmp/ckan-ingest-storage/resources \
      /run/odkn-secrets \
      /etc/odkn-public

# Install CKAN 2.11.7 on Python 3.11 (required by ckanext-odkn >=3.11) + Gunicorn
RUN --mount=type=secret,id=ca_bundle,target=/run/secrets/ca_bundle \
    if [ -s /run/secrets/ca_bundle ]; then \
      export SSL_CERT_FILE=/run/secrets/ca_bundle \
             REQUESTS_CA_BUNDLE=/run/secrets/ca_bundle \
             CURL_CA_BUNDLE=/run/secrets/ca_bundle \
             GIT_SSL_CAINFO=/run/secrets/ca_bundle; \
    fi && \
    git clone --depth 1 --branch ckan-2.11.7 https://github.com/ckan/ckan.git /srv/app/src/ckan && \
    sed 's/^psycopg2==/psycopg2-binary==/' /srv/app/src/ckan/requirements.txt > /tmp/ckan-reqs.txt && \
    pip install --no-cache-dir --upgrade pip "setuptools<81" wheel && \
    pip install --no-cache-dir -r /tmp/ckan-reqs.txt gunicorn && \
    pip install --no-cache-dir --no-deps -e /srv/app/src/ckan && \
    rm -f /tmp/ckan-reqs.txt

ARG CKANEXT_ODKN_REF=feat/duckdb-opa-adapter
ARG CKANEXT_DUCKDB_DATASTORE_REF=main
ARG CKANEXT_SOCIEST_THEME_REF=main

# Pin base CKAN packages so extensions cannot drift SQLAlchemy/Flask/Werkzeug
RUN --mount=type=secret,id=ca_bundle,target=/run/secrets/ca_bundle \
    if [ -s /run/secrets/ca_bundle ]; then \
      export SSL_CERT_FILE=/run/secrets/ca_bundle \
             REQUESTS_CA_BUNDLE=/run/secrets/ca_bundle \
             CURL_CA_BUNDLE=/run/secrets/ca_bundle \
             GIT_SSL_CAINFO=/run/secrets/ca_bundle; \
    fi && \
    pip freeze | grep -E '^[A-Za-z0-9._-]+==' > /tmp/ckan-constraints.txt && \
    pip install --no-cache-dir -c /tmp/ckan-constraints.txt \
      "odkn>=0.5.0,<0.6.0" \
      "duckdb>=1.1.0,<2.0.0" \
      "sqlglot>=25.0.0" \
      "python-magic" \
      -r https://raw.githubusercontent.com/ckan/ckanext-dcat/v2.3.0/requirements.txt \
      "git+https://github.com/okfn/ckanext-envvars.git@v0.0.6#egg=ckanext-envvars" \
      "git+https://github.com/ckan/ckanext-dcat.git@v2.3.0#egg=ckanext-dcat" \
      "git+https://github.com/ckan/ckanext-scheming.git@master#egg=ckanext-scheming" \
      "git+https://github.com/ckan/ckanext-fluent.git@master#egg=ckanext-fluent" \
      "git+https://github.com/ckan/ckanext-geoview.git@v0.3.2#egg=ckanext-geoview" \
      "git+https://github.com/qld-gov-au/ckanext-s3filestore.git@0.11.3#egg=ckanext-s3filestore" && \
    git clone --depth 1 --branch v0.14.0 https://github.com/DataShades/ckanext-permissions.git /srv/app/src/ckanext-permissions && \
    pip install --no-cache-dir -c /tmp/ckan-constraints.txt -e /srv/app/src/ckanext-permissions && \
    git clone --depth 1 --branch main https://github.com/mjanez/ckanext-openapi.git /srv/app/src/ckanext-openapi && \
    pip install --no-cache-dir -c /tmp/ckan-constraints.txt -e /srv/app/src/ckanext-openapi && \
    git clone --depth 1 --branch "${CKANEXT_ODKN_REF}" https://github.com/andres-chirinos/ckanext-odkn.git /srv/app/src/ckanext-odkn && \
    pip install --no-cache-dir --no-build-isolation -c /tmp/ckan-constraints.txt -e /srv/app/src/ckanext-odkn && \
    git clone --depth 1 --branch "${CKANEXT_SOCIEST_THEME_REF}" https://github.com/andres-chirinos/ckanext-sociest-theme.git /srv/app/src/ckanext-sociest-theme && \
    git clone --depth 1 --branch "${CKANEXT_DUCKDB_DATASTORE_REF}" https://github.com/andres-chirinos/ckanext-duckdb-datastore.git /srv/app/src/ckanext-duckdb-datastore && \
    pip install --no-cache-dir --no-deps --no-build-isolation \
      -e /srv/app/src/ckanext-sociest-theme \
      -e /srv/app/src/ckanext-duckdb-datastore && \
    rm -f /tmp/ckan-constraints.txt

# Verify Python dependencies and extension imports at build time
RUN pip check && \
    python3 -c "import pkg_resources, ckan, odkn, duckdb, sqlglot, ckanext.envvars, ckanext.permissions, ckanext.tables, ckanext.dcat, ckanext.scheming, ckanext.fluent, ckanext.geoview, ckanext.s3filestore, ckanext.openapi, ckanext.odkn, ckanext.odkn.adapters.duckdb_opa, ckanext.sociest_theme, ckanext.duckdb_datastore"

# Create WSGI entrypoint for Gunicorn
RUN printf '%s\n' \
    'import os' \
    'from ckan.cli import load_config' \
    'from ckan.config.middleware import make_app' \
    '' \
    'application = make_app(load_config(os.environ.get("CKAN_INI", "/srv/app/ckan.ini")))' \
    > /srv/app/wsgi.py

# Copy INI template, entrypoint, and optional patches
COPY ckan/ckan.ini.template /srv/app/ckan.ini.template
COPY ckan/docker-entrypoint.sh /srv/app/docker-entrypoint.sh
COPY ckan/patches /srv/app/patches

RUN chmod +x /srv/app/docker-entrypoint.sh && \
    chown -R ckan:ckan \
      /srv/app \
      /var/lib/ckan \
      /tmp/ckan-ingest-storage \
      /run/odkn-secrets \
      /etc/odkn-public

USER ckan
WORKDIR /srv/app

# Apply any custom patches if subdirectories exist under /srv/app/patches
RUN for d in $APP_DIR/patches/*; do \
        if [ -d "$d" ]; then \
            for f in $(ls "$d"/*.patch 2>/dev/null | sort -g); do \
                cd "$SRC_DIR/$(basename "$d")" && echo "$0: Applying patch $f" && patch -p1 < "$f" ; \
            done ; \
        fi ; \
    done

EXPOSE 5000
ENTRYPOINT ["/srv/app/docker-entrypoint.sh"]
CMD ["gunicorn", "--workers", "2", "--bind", "0.0.0.0:5000", "--timeout", "120", "--chdir", "/srv/app", "wsgi:application"]
