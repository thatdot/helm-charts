#!/usr/bin/env bash

if [[ -z "$KUBE_NAMESPACE" ]]; then
    echo "Error: no namespace specified"
    echo "Usage: KUBE_NAMESPACE=<namespace> ./install.sh"
    echo "Desired namespace is required to run this script."
    echo "If the default namespace is desired, use:"
    echo "    KUBE_NAMESPACE=default ./install.sh"
    echo "Exiting..."
    exit 1
fi

ns="$KUBE_NAMESPACE"

# Run from this directory so the relative paths below resolve
cd "$(dirname "$0")" || exit 1

# Metrics and Monitoring

# InfluxDB Helm chart
helm upgrade influx influxdb \
    --repo https://helm.influxdata.com/ \
    --install \
    --namespace "$ns" \
    --values influxdb-values.yaml

# Grafana Helm chart
# The admin login is generated on the first run and kept in a Kubernetes secret (see README.md)
if ! kubectl get secret grafana-admin-credentials --namespace "$ns" > /dev/null 2>&1; then
    kubectl create secret generic grafana-admin-credentials \
        --namespace "$ns" \
        --from-literal=admin-user=admin \
        --from-literal=admin-password="$(LC_ALL=C head -c 24 /dev/urandom | base64)"
fi
helm upgrade grafana grafana \
    --repo https://grafana-community.github.io/helm-charts \
    --install \
    --namespace "$ns" \
    --values grafana-values.yaml

