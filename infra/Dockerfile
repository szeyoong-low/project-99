# OpenTofu's own images can't be used directly, so copy the binary out of one:
# https://opentofu.org/docs/v1.13/intro/install/docker/

# Keep the version in step with versions.tf.
FROM ghcr.io/opentofu/opentofu:1.13.13-minimal@sha256:2cacb6e552b6f985af5bd6f8b47f7ac23c4454c04c1d738f87f2477b7d9ee7dd AS tofu

# Alpine for its CA certificates, which `tofu init` needs to fetch providers.
FROM dhi.io/alpine-base:3.24@sha256:d52e3f5c2588747569a9bc35eb90db50d06c72277f424a904ed7445e4ecacb7b
COPY --from=tofu /usr/local/bin/tofu /usr/local/bin/tofu
ENTRYPOINT ["tofu"]
