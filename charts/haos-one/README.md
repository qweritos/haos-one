# haos-one Helm Chart

Run HAOS in a single Kubernetes pod (StatefulSet).

## Install

```
helm install haos-one oci://registry.andrey.wtf/charts/haos-one
```

## Values

| Key | Description | Default |
| --- | ----------- | ------- |
| `replicaCount` | Number of pods | `1` |
| `image.repository` | Container image repository | `qweritos/haos-one` |
| `image.tag` | Image tag | `18.4` |
| `image.pullPolicy` | Image pull policy | `IfNotPresent` |
| `nameOverride` | Override chart name | empty |
| `fullnameOverride` | Override release name | empty |
| `hostNetwork` | Enable host networking | `false` |
| `dnsPolicy` | Pod DNS policy | `Default` |
| `interactiveConsole` | Allocate a terminal and keep stdin open for `kubectl attach -it <pod>` | `true` |
| `useDummyNetworkManager` | Enable dummy NetworkManager inside the container | `true` |
| `useUdevShim` | Supervisor udev compatibility mode (`auto`, `force`, or `off`) | `auto` |
| `service.enabled` | Create a Service | `true` |
| `service.type` | Service type | `ClusterIP` |
| `service.port` | Service port | `8123` |
| `ingress.enabled` | Enable ingress | `false` |
| `ingress.className` | Ingress class name | empty |
| `ingress.annotations` | Ingress annotations | `{}` |
| `ingress.hosts` | Ingress hosts and paths | `[{host: haos.local, paths: [{path: /, pathType: Prefix}]}]` |
| `ingress.tls` | Ingress TLS config | `[]` |
| `serviceMonitor.enabled` | Enable ServiceMonitor | `false` |
| `serviceMonitor.interval` | Scrape interval | `30s` |
| `serviceMonitor.scrapeTimeout` | Scrape timeout | `10s` |
| `serviceMonitor.scheme` | Metrics scheme | `http` |
| `serviceMonitor.honorLabels` | Honor labels from target | `false` |
| `serviceMonitor.labels` | ServiceMonitor labels | `{release: kube-prometheus-stack}` |
| `persistence.enabled` | Mount `/mnt/data` | `false` |
| `persistence.mountPath` | Data mount path | `/mnt/data` |
| `persistence.accessMode` | PVC access mode | `ReadWriteOnce` |
| `persistence.hostPath` | Use hostPath instead of PVC | empty |
| `persistence.existingClaim` | Use an existing PVC | empty |
| `persistence.size` | PVC size | `10Gi` |
| `persistence.storageClass` | PVC storage class | empty |
| `securityContext.privileged` | Run privileged container | `true` |
| `apparmor.unconfined` | Apply unconfined AppArmor profile | `true` |
| `podAnnotations` | Pod annotations | `{}` |
| `resources` | Resource requests/limits | `{}` |
| `nodeSelector` | Node selector | `{}` |
| `tolerations` | Tolerations | `[]` |
| `affinity` | Pod affinity rules | `{}` |

## Example

```
helm install haos-one oci://registry.andrey.wtf/charts/haos-one \
  --set hostNetwork=true \
  --set persistence.hostPath=/var/lib/haos-one
```
