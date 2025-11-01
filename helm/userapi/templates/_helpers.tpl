{{- define "userapi.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "userapi.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name (include "userapi.name" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "userapi.opaName" -}}
{{- printf "%s-opa" (include "userapi.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "userapi.policyConfigMapName" -}}
{{- printf "%s-policy" (include "userapi.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "userapi.bootstrapSecretName" -}}
{{- printf "%s-bootstrap" (include "userapi.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

