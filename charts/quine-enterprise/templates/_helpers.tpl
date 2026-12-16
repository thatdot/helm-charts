{{/*
Expand the name of the chart.
*/}}
{{- define "quine-enterprise.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "quine-enterprise.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "quine-enterprise.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "quine-enterprise.labels" -}}
helm.sh/chart: {{ include "quine-enterprise.chart" . }}
{{ include "quine-enterprise.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "quine-enterprise.selectorLabels" -}}
app.kubernetes.io/name: {{ include "quine-enterprise.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "quine-enterprise.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "quine-enterprise.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Cluster Join Type
*/}}
{{- define "quine-enterprise.clusterJoinTypeConfiguration" -}}
{{- if gt (int .Values.hostCount) 1 }}
-Dquine.cluster.cluster-join.type=dns-entry 
{{- end }}
{{- end }}

{{/* 
Update Strategy
NOTE: A cluster can use a rolling update, but two different single hosts should
not share the persistor.
*/}}
{{- define "quine-enterprise.strategy" -}}
{{ if gt (int .Values.hostCount) 1 }} RollingUpdate
{{- else }} Recreate
{{- end}}
{{- end }}


{{/*
Log Level Configuration Section
*/}}
{{- define "quine-enterprise.logLevelConfiguration" -}}
-Dthatdot.loglevel={{ .Values.thatdot.logLevel }}
{{- with .Values.thatdot.auditLogLevel }}
-Dthatdot.audit.loglevel={{ . }}
{{- end }}
{{- end }}

{{/*
Persistence Config Section
*/}}
{{- define "quine-enterprise.persistenceConfiguration" -}}
-Dquine.persistence.journal-enabled={{ .Values.persistence.journalEnabled }}
-Dquine.persistence.snapshot-schedule={{ .Values.persistence.snapshotSchedule }}
-Dquine.persistence.snapshot-singleton={{ .Values.persistence.snapshotSingleton }}
-Dquine.persistence.standing-query-schedule={{ .Values.persistence.standingQuerySchedule }}
-Dquine.persistence.effect-order={{ .Values.persistence.effectOrder }}
{{- end }}

{{/*
Webserver Config Section
*/}}
{{- define "quine-enterprise.webserverConfiguration" -}}
-Dquine.webserver.enabled={{ .Values.webserver.enabled }}
-Dquine.webserver.address={{ .Values.webserver.address }}
-Dquine.webserver.port={{ .Values.webserver.port }}
-Dquine.webserver.use-tls={{ .Values.webserver.useTls }}
-Dquine.webserver.use-mtls.enabled={{ .Values.webserver.useMTls.enabled }}
{{- $mtls := include "quine-enterprise.webserverMTlsSecret" . | fromYaml }}
{{- if $mtls.name }}
-Dquine.webserver.use-mtls.trust-store.path=/etc/thatdot/webserver-mtls/{{ $mtls.truststoreKey }}
{{- else if and .Values.webserver.useMTls.trustStore .Values.webserver.useMTls.trustStore.path .Values.webserver.useMTls.trustStore.password }}
-Dquine.webserver.use-mtls.trust-store.path={{ .Values.webserver.useMTls.trustStore.path }}
-Dquine.webserver.use-mtls.trust-store.password={{ .Values.webserver.useMTls.trustStore.password }}
{{- end }}
{{- if .Values.webserver.useMTls.healthEndpoints }}
-Dquine.webserver.use-mtls.health-endpoints.enabled={{ .Values.webserver.useMTls.healthEndpoints.enabled }}
-Dquine.webserver.use-mtls.health-endpoints.port={{ .Values.webserver.useMTls.healthEndpoints.port }}
{{- end }}
{{- end }}

{{/*
Webserver Advertise Config Section
*/}}
{{- define "quine-enterprise.webserverAdvertiseConfiguration" -}}
{{- if .Values.webserverAdvertise.enabled }}
{{- if .Values.webserverAdvertise.address }}
-Dquine.webserver-advertise.address={{ .Values.webserverAdvertise.address }}
{{- end }}
{{- if .Values.webserverAdvertise.port }}
-Dquine.webserver-advertise.port={{ .Values.webserverAdvertise.port }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Store Config Section
*/}}
{{- define "quine-enterprise.storeConfiguration" -}}
{{- if .Values.cassandra.enabled }}

-Dquine.store.type=cassandra
-Dquine.store.keyspace={{ .Values.cassandra.keyspace }}
-Dquine.store.should-create-keyspace={{ .Values.cassandra.shouldCreateKeyspace }}
-Dquine.store.should-create-tables={{ .Values.cassandra.shouldCreateTables }}
-Dquine.store.replication-factor={{ .Values.cassandra.replicationFactor }}
-Dquine.store.read-consistency={{ .Values.cassandra.readConsistency }}
-Dquine.store.write-consistency={{ .Values.cassandra.writeConsistency }}
-Dquine.store.local-datacenter={{ .Values.cassandra.localDatacenter }}
-Dquine.store.read-timeout={{ .Values.cassandra.readTimeout }}
-Dquine.store.write-timeout={{ .Values.cassandra.writeTimeout }}

{{- else }}
-Dquine.store.type=empty
{{- end }}
{{- end }}

{{/*
Cassandra Auth Environment
*/}}
{{- define "quine-enterprise.cassandraAuthEnv" -}}
{{- if .Values.cassandra.plaintextAuth.enabled }}
- name: CONFIG_FORCE_datastax__java__driver_advanced_auth__provider_class
  value: PlainTextAuthProvider
- name: CONFIG_FORCE_datastax__java__driver_advanced_auth__provider_username
  value: {{ .Values.cassandra.plaintextAuth.username | quote }}
- name: CONFIG_FORCE_datastax__java__driver_advanced_auth__provider_password
{{- if .Values.cassandra.plaintextAuth.passwordExistingSecret }}
  valueFrom:
    secretKeyRef:
      name: {{ required "If using cassandra.plaintextAuth.passwordExistingSecret, name must be set"
               .Values.cassandra.plaintextAuth.passwordExistingSecret.name }}
      key: {{ required "If using cassandra.plaintextAuth.passwordExistingSecret, key must be set" 
              .Values.cassandra.plaintextAuth.passwordExistingSecret.key }}
{{- else }}
  value: {{ .Values.cassandra.plaintextAuth.password | quote }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Exec action for the loopback health endpoint. The health endpoints listen on 127.0.0.1, which the kubelet
cannot reach with httpGet. The command needs only bash: it sends one HTTP request through /dev/tcp and
succeeds when the status code is 2xx, so it works in images that have no curl. A status line with no reason
phrase leaves a carriage return on the code, which the command removes.
*/}}
{{- define "quine-enterprise.loopbackHealthExec" -}}
exec:
  command:
    - /bin/bash
    - -c
    - >-
      exec 3<>/dev/tcp/127.0.0.1/{{ .Values.webserver.useMTls.healthEndpoints.port }}
      && printf 'GET /api/v2/system/liveness HTTP/1.0\r\nHost: localhost\r\nConnection: close\r\n\r\n' >&3
      && read -r _ code _ <&3
      && code=${code%$'\r'}
      && [[ $code == 2[0-9][0-9] ]]
{{- end }}

{{/*
Health check used by every probe.
- Without mTLS the kubelet calls the liveness endpoint.
- With mTLS the kubelet cannot call the webserver:
  - with the health endpoints enabled, the check runs inside the container
    against them on the loopback address;
  - otherwise it only checks that the webserver port accepts connections.
*/}}
{{- define "quine-enterprise.probeHandler" -}}
{{- if not .Values.webserver.useMTls.enabled -}}
httpGet:
  path: /api/v2/system/liveness
  port: {{ .Values.webserver.port }}
  {{- if .Values.webserver.useTls }}
  scheme: HTTPS
  {{- end }}
{{- else if .Values.webserver.useMTls.healthEndpoints.enabled -}}
{{ include "quine-enterprise.loopbackHealthExec" . }}
{{- else -}}
tcpSocket:
  port: {{ .Values.webserver.port }}
{{- end }}
{{- end }}

{{/*
Startup, Liveness and Readiness Probes
The startup probe gives a member up to 5 minutes to start (for example while
the keyspace and tables are created) before the liveness probe takes over.
There is nothing to probe when the webserver is disabled.
*/}}
{{- define "quine-enterprise.probes" -}}
{{- if .Values.webserver.enabled -}}
startupProbe:
  {{- include "quine-enterprise.probeHandler" . | nindent 2 }}
  periodSeconds: 5
  timeoutSeconds: 5
  failureThreshold: 60
livenessProbe:
  {{- include "quine-enterprise.probeHandler" . | nindent 2 }}
  timeoutSeconds: 10
readinessProbe:
  {{- include "quine-enterprise.probeHandler" . | nindent 2 }}
  timeoutSeconds: 10
{{- end }}
{{- end }}

{{/*
Metrics Configuration Section
*/}}
{{- define "quine-enterprise.metricsConfiguration" -}}
{{- if .Values.metrics.influx.enabled }}
-Dquine.metrics-reporters.1.type=influxdb
-Dquine.metrics-reporters.1.database={{ .Values.metrics.influx.database }}
-Dquine.metrics-reporters.1.period={{ .Values.metrics.influx.period }}
-Dquine.metrics-reporters.1.scheme={{ .Values.metrics.influx.scheme }}
-Dquine.metrics-reporters.1.host={{ .Values.metrics.influx.host }}
-Dquine.metrics-reporters.1.port={{ .Values.metrics.influx.port }}
{{- end }}
{{- end }}

{{/*
License Key Secret Validation Section
*/}}
{{- define "quine-enterprise.licenseKeyValidation" -}}
{{- if not .Values.licenseKeySecret.name }}
{{- fail "licenseKeySecret.name is required. Please provide a valid license key secret from thatDot." }}
{{- end }}
{{- if not .Values.licenseKeySecret.key }}
{{- fail "licenseKeySecret.key is required. Please specify the key containing the license key in the secret." }}
{{- end }}
{{- end }}

{{/*
OIDC Configuration Section
*/}}
{{- define "quine-enterprise.oidcConfiguration" -}}
{{- if .Values.oidc.enabled }}
{{- if not .Values.oidc.provider.locationUrl }}
{{- fail "oidc.provider.locationUrl is required when oidc.enabled is true" }}
{{- end }}
{{- if not .Values.oidc.provider.authorizationUrl }}
{{- fail "oidc.provider.authorizationUrl is required when oidc.enabled is true" }}
{{- end }}
{{- if not .Values.oidc.provider.tokenUrl }}
{{- fail "oidc.provider.tokenUrl is required when oidc.enabled is true" }}
{{- end }}
{{- if not .Values.oidc.provider.loginPath }}
{{- fail "oidc.provider.loginPath is required when oidc.enabled is true" }}
{{- end }}
{{- if not .Values.oidc.client.existingSecret.name }}
{{- fail "oidc.client.existingSecret.name is required when oidc.enabled is true" }}
{{- end }}
{{- if not .Values.oidc.session.autoGenerate }}
{{- if not .Values.oidc.session.existingSecret.name }}
{{- fail "oidc.session.existingSecret.name is required when oidc.enabled is true and autoGenerate is false" }}
{{- end }}
{{- if not .Values.oidc.session.existingSecret.key }}
{{- fail "oidc.session.existingSecret.key is required when oidc.enabled is true and autoGenerate is false" }}
{{- end }}
{{- end }}
-Dquine.auth.oidc.full.provider.location-url="{{ .Values.oidc.provider.locationUrl }}"
-Dquine.auth.oidc.full.provider.authorization-url="{{ .Values.oidc.provider.authorizationUrl }}"
-Dquine.auth.oidc.full.provider.token-url="{{ .Values.oidc.provider.tokenUrl }}"
-Dquine.auth.oidc.full.provider.login-path="{{ .Values.oidc.provider.loginPath }}"
{{- with .Values.oidc.provider.accessTokenAudience }}
-Dquine.auth.oidc.full.provider.access-token-audience="{{ . }}"
{{- end }}
{{- with .Values.oidc.provider.resourceUri }}
-Dquine.auth.oidc.full.provider.resource-uri="{{ . }}"
{{- end }}
-Dquine.auth.session.expiration-seconds={{ .Values.oidc.session.expirationSeconds }}
-Dquine.auth.session.secure-cookies={{ .Values.oidc.session.secureCookies }}
{{- end }}
{{- end }}

{{/*
Webserver mTLS truststore taken from a Kubernetes secret
(webserver.useMTls.trustStore.existingSecret). The secret is mounted read-only. The password reaches the
process as an environment variable, so it is not in JDK_JAVA_OPTIONS, which the JVM prints at startup.
*/}}
{{- define "quine-enterprise.webserverMTlsSecret" -}}
{{- (.Values.webserver.useMTls.trustStore | default dict).existingSecret | default dict | toYaml }}
{{- end }}

{{- define "quine-enterprise.webserverTlsEnv" -}}
{{- $mtls := include "quine-enterprise.webserverMTlsSecret" . | fromYaml }}
{{- if $mtls.name }}
- name: CONFIG_FORCE_quine_webserver_use__mtls_trust__store_password
  valueFrom:
    secretKeyRef:
      name: {{ $mtls.name }}
      key: {{ $mtls.passwordKey }}
{{- end }}
{{- end }}

{{- define "quine-enterprise.webserverTlsVolumeMounts" -}}
{{- if (include "quine-enterprise.webserverMTlsSecret" . | fromYaml).name }}
- name: webserver-mtls
  mountPath: /etc/thatdot/webserver-mtls
  readOnly: true
{{- end }}
{{- end }}

{{- define "quine-enterprise.webserverTlsVolumes" -}}
{{- $mtls := include "quine-enterprise.webserverMTlsSecret" . | fromYaml }}
{{- if $mtls.name }}
- name: webserver-mtls
  secret:
    secretName: {{ $mtls.name }}
{{- end }}
{{- end }}
