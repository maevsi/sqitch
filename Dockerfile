# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# check=skip=SecretsUsedInArgOrEnv

##############################
# The sqitch image ships no package manager, so tini comes from Debian.
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS tini

# renovate: datasource=deb distro=debian depName=tini suite=trixie
ENV TINI_VERSION="0.19.0-3+b8"

RUN apt-get update \
    && apt-get install --no-install-recommends --yes tini="${TINI_VERSION}"


##############################
FROM sqitch/sqitch:v1.6.1.4@sha256:e0934eab9f7dd00c7467361e09970a553c10d971155e10ef2c3410242eb95dbc AS prepare

# tini forwards stop signals to the whole process group, as `sh -c` in the entrypoint does not pass them on.
COPY --from=tini /usr/bin/tini-static /usr/bin/tini

WORKDIR /srv/app


##############################
FROM prepare AS development

VOLUME /srv/app

ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/srv/app/docker-entrypoint.sh"]
CMD ["sqitch", "--chdir", "src", "deploy"]


###########################
FROM prepare AS build

COPY ./src ./


###########################
# Alpine packages no sqitch (https://github.com/sqitchers/sqitch/issues/351#issuecomment-614153859), so it comes from CPAN.
# Its dependencies come from Alpine where packaged, as compiling them from CPAN takes minutes, which leaves a few pure-Perl ones for cpanm.
FROM ghcr.io/maevsi/postgres:2.0.6@sha256:3c10077caaa2c576d49db4d03cf0d9177b01fcbf6448796df51483b5e6de26af AS postgres-base

ENV POSTGRES_DB=ci_database
# hadolint ignore=DL3064
ENV POSTGRES_PASSWORD_FILE=/run/secrets/postgres-password
ENV POSTGRES_USER=ci

# renovate: datasource=cpan depName=App::Sqitch
ENV SQITCH_VERSION="v1.6.1"
# sqitch fails with "Cannot determine local time zone" otherwise, as Alpine has no /etc/localtime.
ENV TZ=UTC

WORKDIR /srv/app

SHELL ["/bin/ash", "-eo", "pipefail", "-c"]

# renovate: datasource=repology depName=alpine_3_24/jq
ARG JQ_VERSION="1.8.2-r0"
# renovate: datasource=repology depName=alpine_3_24/make
ARG MAKE_VERSION="4.4.1-r4"
# renovate: datasource=repology depName=alpine_3_24/perl-algorithm-backoff
ARG PERL_ALGORITHM_BACKOFF_VERSION="0.010-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-app-cpanminus
ARG PERL_APP_CPANMINUS_VERSION="1.7048-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-clone
ARG PERL_CLONE_VERSION="0.50-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-datetime
ARG PERL_DATETIME_VERSION="1.66-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-datetime-timezone
ARG PERL_DATETIME_TIMEZONE_VERSION="2.72-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-dbd-pg
ARG PERL_DBD_PG_VERSION="3.20.2-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-devel-stacktrace
ARG PERL_DEVEL_STACKTRACE_VERSION="2.05-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-encode-locale
ARG PERL_ENCODE_LOCALE_VERSION="1.05-r5"
# renovate: datasource=repology depName=alpine_3_24/perl-file-which
ARG PERL_FILE_WHICH_VERSION="1.27-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-hash-merge
ARG PERL_HASH_MERGE_VERSION="0.302-r3"
# renovate: datasource=repology depName=alpine_3_24/perl-ipc-run3
ARG PERL_IPC_RUN3_VERSION="0.049-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-ipc-system-simple
ARG PERL_IPC_SYSTEM_SIMPLE_VERSION="1.30-r3"
# renovate: datasource=repology depName=alpine_3_24/perl-list-moreutils
ARG PERL_LIST_MOREUTILS_VERSION="0.430-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-module-build
ARG PERL_MODULE_BUILD_VERSION="0.4234-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-module-runtime
ARG PERL_MODULE_RUNTIME_VERSION="0.018-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-moo
ARG PERL_MOO_VERSION="2.005005-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-moox-types-mooselike
ARG PERL_MOOX_TYPES_MOOSELIKE_VERSION="0.29-r4"
# renovate: datasource=repology depName=alpine_3_24/perl-namespace-autoclean
ARG PERL_NAMESPACE_AUTOCLEAN_VERSION="0.31-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-params-util
ARG PERL_PARAMS_UTIL_VERSION="1.102-r6"
# renovate: datasource=repology depName=alpine_3_24/perl-path-class
ARG PERL_PATH_CLASS_VERSION="0.37-r4"
# renovate: datasource=repology depName=alpine_3_24/perl-perlio-utf8_strict
ARG PERL_PERLIO_UTF8_STRICT_VERSION="0.010-r4"
# renovate: datasource=repology depName=alpine_3_24/perl-pod-parser
ARG PERL_POD_PARSER_VERSION="1.67-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-string-shellquote
ARG PERL_STRING_SHELLQUOTE_VERSION="1.04-r5"
# renovate: datasource=repology depName=alpine_3_24/perl-sub-exporter
ARG PERL_SUB_EXPORTER_VERSION="0.991-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-term-readkey
ARG PERL_TERM_READKEY_VERSION="2.38-r12"
# renovate: datasource=repology depName=alpine_3_24/perl-test-exception
ARG PERL_TEST_EXCEPTION_VERSION="0.43-r4"
# renovate: datasource=repology depName=alpine_3_24/perl-try-tiny
ARG PERL_TRY_TINY_VERSION="0.32-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-type-tiny
ARG PERL_TYPE_TINY_VERSION="2.010001-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-uri
ARG PERL_URI_VERSION="5.34-r0"
# renovate: datasource=repology depName=alpine_3_24/perl-uri-db
ARG PERL_URI_DB_VERSION="0.23-r1"
# renovate: datasource=repology depName=alpine_3_24/perl-yaml-tiny
ARG PERL_YAML_TINY_VERSION="1.76-r0"
RUN apk add --no-cache \
    jq="${JQ_VERSION}" \
    make="${MAKE_VERSION}" \
    perl-algorithm-backoff="${PERL_ALGORITHM_BACKOFF_VERSION}" \
    perl-app-cpanminus="${PERL_APP_CPANMINUS_VERSION}" \
    perl-clone="${PERL_CLONE_VERSION}" \
    perl-datetime="${PERL_DATETIME_VERSION}" \
    perl-datetime-timezone="${PERL_DATETIME_TIMEZONE_VERSION}" \
    perl-dbd-pg="${PERL_DBD_PG_VERSION}" \
    perl-devel-stacktrace="${PERL_DEVEL_STACKTRACE_VERSION}" \
    perl-encode-locale="${PERL_ENCODE_LOCALE_VERSION}" \
    perl-file-which="${PERL_FILE_WHICH_VERSION}" \
    perl-hash-merge="${PERL_HASH_MERGE_VERSION}" \
    perl-ipc-run3="${PERL_IPC_RUN3_VERSION}" \
    perl-ipc-system-simple="${PERL_IPC_SYSTEM_SIMPLE_VERSION}" \
    perl-list-moreutils="${PERL_LIST_MOREUTILS_VERSION}" \
    perl-module-build="${PERL_MODULE_BUILD_VERSION}" \
    perl-module-runtime="${PERL_MODULE_RUNTIME_VERSION}" \
    perl-moo="${PERL_MOO_VERSION}" \
    perl-moox-types-mooselike="${PERL_MOOX_TYPES_MOOSELIKE_VERSION}" \
    perl-namespace-autoclean="${PERL_NAMESPACE_AUTOCLEAN_VERSION}" \
    perl-params-util="${PERL_PARAMS_UTIL_VERSION}" \
    perl-path-class="${PERL_PATH_CLASS_VERSION}" \
    perl-perlio-utf8_strict="${PERL_PERLIO_UTF8_STRICT_VERSION}" \
    perl-pod-parser="${PERL_POD_PARSER_VERSION}" \
    perl-string-shellquote="${PERL_STRING_SHELLQUOTE_VERSION}" \
    perl-sub-exporter="${PERL_SUB_EXPORTER_VERSION}" \
    perl-term-readkey="${PERL_TERM_READKEY_VERSION}" \
    perl-test-exception="${PERL_TEST_EXCEPTION_VERSION}" \
    perl-try-tiny="${PERL_TRY_TINY_VERSION}" \
    perl-type-tiny="${PERL_TYPE_TINY_VERSION}" \
    perl-uri="${PERL_URI_VERSION}" \
    perl-uri-db="${PERL_URI_DB_VERSION}" \
    perl-yaml-tiny="${PERL_YAML_TINY_VERSION}" \
  && cpanm --notest --quiet "App::Sqitch@${SQITCH_VERSION}" \
  && rm -rf /root/.cpanm \
  && mkdir -p /run/secrets \
  && echo "gizmosql"      > /run/secrets/postgres-role-service-gizmosql-username \
  && echo "grafana"       > /run/secrets/postgres-role-service-grafana-username \
  && echo "postgres"      > /run/secrets/postgres-password \
  && echo "postgraphile"  > /run/secrets/postgres-role-service-postgraphile-username \
  && echo "reccoom"       > /run/secrets/postgres-role-service-reccoom-username \
  && echo "vibetype"      > /run/secrets/postgres-role-service-vibetype-username \
  && echo "zammad"        > /run/secrets/postgres-role-service-zammad-username \
  && echo "placeholder" | tee \
    /run/secrets/postgres-role-service-gizmosql-password \
    /run/secrets/postgres-role-service-grafana-password \
    /run/secrets/postgres-role-service-postgraphile-password \
    /run/secrets/postgres-role-service-reccoom-password \
    /run/secrets/postgres-role-service-vibetype-password \
    /run/secrets/postgres-role-service-zammad-password \
    /dev/null

COPY ./src ./src
COPY ./test ./test


##############################
FROM postgres-base AS test-build

SHELL ["/bin/ash", "-eo", "pipefail", "-c"]

RUN docker-entrypoint.sh postgres & \
  while ! pg_isready --host localhost --username ci --port 5432; do sleep 1; done \
  && sqitch --chdir src deploy --target db:pg://ci:postgres@/ci_database \
  && pg_dump --schema-only --host localhost --username ci --port 5432 --exclude-schema vibetype* --restrict-key=restrictkey ci_database | sed -e '/^-- Dumped/d' > schema_other.sql \
  && pg_dump --schema-only --host localhost --username ci --port 5432 --schema vibetype* --restrict-key=restrictkey ci_database | sed -e '/^-- Dumped/d' > schema_vibetype.sql \
  && psql --host localhost --username ci --dbname ci_database --quiet --file ./test/logic/main.sql \
    --variable TEST_DIRECTORY=./test/logic --variable ON_ERROR_STOP=on \
  && sqitch --chdir src revert --target db:pg://ci:postgres@/ci_database


##############################
FROM postgres-base AS benchmark

RUN docker-entrypoint.sh postgres & \
  while ! pg_isready --host localhost --username ci --port 5432; do sleep 1; done \
  && sqitch --chdir src deploy --target db:pg://ci:postgres@/ci_database \
  && ./test/benchmark/run.sh benchmark_results.json "pg://ci:postgres@localhost/ci_database"

##############################
FROM test-build AS test

COPY ./test/fixture/schema_other.definition.sql ./test/fixture/schema_vibetype.definition.sql ./

RUN diff schema_other.definition.sql schema_other.sql \
  && diff schema_vibetype.definition.sql schema_vibetype.sql


##############################
FROM prepare AS collect

COPY --from=test /srv/app/schema_vibetype.sql /dev/null
COPY --from=build /srv/app ./


##############################
FROM collect AS production

# used in docker entrypoint
ENV ENV=production

COPY ./docker-entrypoint.sh /srv/app/docker-entrypoint.sh
COPY --from=collect /srv/app ./

ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/srv/app/docker-entrypoint.sh"]
CMD ["sqitch", "deploy"]
