{{/*
Expand the name of the chart.
*/}}
{{- define "syftbox-minio.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "syftbox-minio.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "syftbox-minio.labels" -}}
helm.sh/chart: {{ include "syftbox-minio.chart" . }}
{{ include "syftbox-minio.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "syftbox-minio.selectorLabels" -}}
app.kubernetes.io/name: {{ include "syftbox-minio.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
