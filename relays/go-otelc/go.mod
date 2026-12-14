module github.com/signadot/context-propagation-matrix/relays/go-otelc

go 1.26.0

// Naive app dependencies only — no tracing library is imported by main.go.
// Versions pinned exactly (Dependabot bumps them); kafka-go because it is the
// only Kafka client otelc instruments.
require (
	github.com/rabbitmq/amqp091-go v1.17.0
	github.com/segmentio/kafka-go v0.4.51
	github.com/signadot/context-propagation-matrix/gen v0.0.0-00010101000000-000000000000
	google.golang.org/grpc v1.85.0
)

// Compile-time instrumentation, declared in otel.instrumentation.go (a
// `//go:build tools` file that never compiles into the binary) and woven in by
// `go tool otelc go build`. Since otelc 1.3.0 the instrumentations live in
// their own module family, go.opentelemetry.io/otelc-contrib, with their own
// versions; `go tool otelc pin` picked these from the imports above (one per
// library, client/server and producer/consumer halves separately) and
// Dependabot bumps them (the `otelc-contrib` group). The toolchain itself is
// the `tool` directive below, pinned by pins.yaml `otelc` and moved by
// bump-agents.yml.
require (
	go.opentelemetry.io/otelc-contrib/instrumentation/github.com/rabbitmq/amqp091-go/otelcamqp091 v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/github.com/segmentio/kafka-go/otelckafka/consumer v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/github.com/segmentio/kafka-go/otelckafka/producer v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/go.opentelemetry.io/otel/init v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/google.golang.org/grpc/otelcgrpc/client v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/google.golang.org/grpc/otelcgrpc/server v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/log/otelclog v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/net/http/otelchttp/client v0.1.0
	go.opentelemetry.io/otelc-contrib/instrumentation/net/http/otelchttp/server v0.1.0
)

require (
	github.com/bmatcuk/doublestar/v4 v4.10.3 // indirect
	github.com/dave/dst v0.28.0 // indirect
	github.com/gofrs/flock v0.13.1 // indirect
	github.com/klauspost/compress v1.20.3 // indirect
	github.com/pierrec/lz4/v4 v4.1.33 // indirect
	github.com/pmezard/go-difflib v1.0.0 // indirect
	github.com/urfave/cli/v3 v3.14.0 // indirect
	github.com/valyala/bytebufferpool v1.0.0 // indirect
	github.com/valyala/fasttemplate v1.2.2 // indirect
	go.opentelemetry.io/otelc v1.3.0 // indirect
	go.yaml.in/yaml/v3 v3.0.5 // indirect
	golang.org/x/mod v0.42.0 // indirect
	golang.org/x/net v0.62.0 // indirect
	golang.org/x/sync v0.25.0 // indirect
	golang.org/x/sys v0.50.0 // indirect
	golang.org/x/text v0.44.0 // indirect
	golang.org/x/tools v0.52.0 // indirect
	google.golang.org/genproto/googleapis/rpc v0.0.0-20261110000943-09e21b237f2c // indirect
	google.golang.org/protobuf v1.36.12 // indirect
)

require (
	github.com/beorn7/perks v1.0.1 // indirect
	github.com/cenkalti/backoff/v5 v5.0.3 // indirect
	github.com/cespare/xxhash/v2 v2.3.0 // indirect
	github.com/go-logr/logr v1.4.4 // indirect
	github.com/go-logr/stdr v1.2.2 // indirect
	github.com/google/uuid v1.6.0 // indirect
	github.com/grpc-ecosystem/grpc-gateway/v2 v2.31.0 // indirect
	github.com/munnerz/goautoneg v0.0.0-20191010083416-a7dc8b61c822 // indirect
	github.com/prometheus/client_golang v1.24.1 // indirect
	github.com/prometheus/client_model v0.6.3 // indirect
	github.com/prometheus/common v0.72.0 // indirect
	github.com/prometheus/otlptranslator v1.0.0 // indirect
	github.com/prometheus/procfs v0.22.0 // indirect
	go.opentelemetry.io/auto/sdk v1.2.1 // indirect
	go.opentelemetry.io/contrib/bridges/prometheus v0.72.0 // indirect
	go.opentelemetry.io/contrib/exporters/autoexport v0.72.0 // indirect
	go.opentelemetry.io/contrib/instrumentation/runtime v0.72.0 // indirect
	go.opentelemetry.io/contrib/propagators/autoprop v0.72.0 // indirect
	go.opentelemetry.io/contrib/propagators/aws v1.47.0 // indirect
	go.opentelemetry.io/contrib/propagators/b3 v1.47.0 // indirect
	go.opentelemetry.io/contrib/propagators/jaeger v1.47.0 // indirect
	go.opentelemetry.io/contrib/propagators/ot v1.47.0 // indirect
	go.opentelemetry.io/otel v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploggrpc v0.23.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploghttp v0.23.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetricgrpc v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetrichttp v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlptrace v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/prometheus v0.69.0 // indirect
	go.opentelemetry.io/otel/exporters/stdout/stdoutlog v0.23.0 // indirect
	go.opentelemetry.io/otel/exporters/stdout/stdoutmetric v1.47.0 // indirect
	go.opentelemetry.io/otel/exporters/stdout/stdouttrace v1.47.0 // indirect
	go.opentelemetry.io/otel/log v1.47.0 // indirect
	go.opentelemetry.io/otel/metric v1.47.0 // indirect
	go.opentelemetry.io/otel/sdk v1.47.0 // indirect
	go.opentelemetry.io/otel/sdk/log v1.47.0 // indirect
	go.opentelemetry.io/otel/sdk/metric v1.47.0 // indirect
	go.opentelemetry.io/otel/trace v1.47.0 // indirect
	go.opentelemetry.io/otelc-contrib/instrumentation/github.com/segmentio/kafka-go/otelckafka v0.1.0 // indirect
	go.opentelemetry.io/otelc-contrib/instrumentation/go.opentelemetry.io/otel/sdk/trace/otelctrace v0.1.0 // indirect
	go.opentelemetry.io/otelc-contrib/instrumentation/go.opentelemetry.io/otel/trace/otelctrace v0.1.0 // indirect
	go.opentelemetry.io/otelc-contrib/instrumentation/google.golang.org/grpc/otelcgrpc v0.1.0 // indirect
	go.opentelemetry.io/otelc-contrib/instrumentation/net/http/otelchttp v0.1.0 // indirect
	go.opentelemetry.io/otelc-contrib/pkg/runtime v0.1.0 // indirect
	go.opentelemetry.io/otelc/pkg v0.1.0 // indirect
	go.opentelemetry.io/proto/otlp v1.11.1 // indirect
	go.uber.org/multierr v1.11.0 // indirect
	google.golang.org/genproto/googleapis/api v0.0.0-20260928230214-8a89bd6388cc // indirect
)

// The generated stubs live in this repository (see gen/go.mod).
replace github.com/signadot/context-propagation-matrix/gen => ../../gen

tool go.opentelemetry.io/otelc/tool/cmd/otelc
