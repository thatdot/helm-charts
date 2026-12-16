## Monitoring Stack Extras

Use these scripts to easily setup a monitoring stack for a Quine
instance or Quine Enterprise cluster.

This extra installs InfluxDB v1 via the [Official Helm
chart](https://github.com/influxdata/helm-charts)

This extra installs Grafana via the [Grafana Community Helm
chart](https://github.com/grafana-community/helm-charts)

### Usage

To install the monitoring stack in the `thatdot-example` namespace:

```
KUBE_NAMESPACE=thatdot-example ./install.sh
```

To uninstall the monitoring stack in the `thatdot-example namespace:

```
KUBE_NAMESPACE=thatdot-example ./uninstall.sh
```

### Quine Metrics Configuration

To configure a Quine instance or Quine Enterprise cluster to use the newly
created influxDB for metrics, add the following to your
`quine-enterprise-values.yaml` file:

```
# Settings for InfluxDB metrics.
metrics:
  influx:
    enabled: true
    host: influx-influxdb
```

**Note:** the above assumes that the InfluxDB instance is located in the same
namespace as the Quine instance/cluster. If they are located in different
namespaces you must specify the host with the fully qualified domain for that
namespace (Ex: `influx-influxdb.thatdot-example`). See: [namespaces of
services](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/#namespaces-of-services).

### Access Grafana Dashboard

Assuming that the metrics stack has been installed in a namespace called
"thatdot-example".

Port forward the deployment to access locally:

```
kubectl -n thatdot-example port-forward deploy/grafana 3000:3000
```

Log into the Grafana server with browser. "Quine" dashboard is preconfigured.

The Grafana chart generates the admin password on the first install and keeps
it in the `grafana` secret. The username is `admin`. Read the password with:

```
kubectl -n thatdot-example get secret grafana \
  -o jsonpath='{.data.admin-password}' | base64 --decode
```

Earlier versions of this example shipped a fixed admin password in a
`grafana-admin-credentials` secret. Running `install.sh` again replaces that
login with a generated one. The old secret is then unused and can be deleted:

```
kubectl -n thatdot-example delete secret grafana-admin-credentials
```

This holds for the example as shipped, where Grafana keeps no data across
restarts. If you added persistent storage or an external database to Grafana,
the old login survives the upgrade. Reset it with:

```
kubectl -n thatdot-example exec deploy/grafana -- \
  grafana cli admin reset-admin-password '<new password>'
```
