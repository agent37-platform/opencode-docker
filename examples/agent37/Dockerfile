# OpenCode as an always-on Agent37 instance, running on Agent37's managed model.
#
# Build the base image first (docker build -t opencode-docker ..), or replace
# the FROM line with a public tag you pushed, e.g. ghcr.io/you/opencode-docker:v1.
#
# Every Agent37 instance boots with AGENT37_LLM_PROXY_URL and
# AGENT37_MANAGED_TOKEN in its environment (an OpenAI-compatible endpoint,
# metered to the instance budget). The config below references those variables
# at load time, so no credential is baked into the image, and the token being
# reissued on every restart is a non-event.
FROM opencode-docker

# Global user config: Agent37's managed model as the default provider.
COPY --chown=opencode:opencode opencode.json /home/opencode/.config/opencode/opencode.json

# An instance needs a long-running main process. The OpenCode server is that
# process: register the template with default_port 4096 and the instance URL
# routes to it (the web UI and the HTTP API, behind basic auth).
# Set OPENCODE_SERVER_PASSWORD in the instance env on the create call.
CMD ["opencode", "web", "--hostname", "0.0.0.0", "--port", "4096"]
