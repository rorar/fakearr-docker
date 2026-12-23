# Packages https://github.com/elfhosted/fakearr (CC BY-NC 4.0).
# The upstream source is fetched at build time and is not stored in this repository.

FROM alpine:3.25 AS source

RUN apk add --no-cache ca-certificates git

ARG UPSTREAM_REPO=https://github.com/elfhosted/fakearr.git
ARG UPSTREAM_REF=5a3c4a88e16df5f44ec076224c9a28942f58120e

WORKDIR /src
RUN git clone --no-checkout "$UPSTREAM_REPO" . \
    && git checkout --detach "$UPSTREAM_REF" \
    && rm -rf .git .env* ./*.env


# Upstream uses python:3.9-slim, which gets no security updates since October 2025.
FROM python:3.14-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    FLASK_APP=fakearr.py

# The workflow passes a new value every day. It invalidates the cache of the RUN steps below,
# so that they install the current patches.
ARG PATCH_LEVEL=none

RUN echo "patch level: $PATCH_LEVEL" \
    && apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Upstream pins old versions of these packages. They have known vulnerabilities, and Werkzeug 2.2.2
# does not start on Python 3.14.
COPY --from=source /src/requirements.txt ./
RUN echo "patch level: $PATCH_LEVEL" \
    && pip install --no-cache-dir -r requirements.txt \
    && pip install --no-cache-dir --upgrade pip flask requests urllib3 uvicorn werkzeug \
    && pip check

COPY --from=source /src/ ./

EXPOSE 5001

# The base image has no curl. The opener ignores HTTP_PROXY, because a proxy cannot reach this loopback address.
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD ["python", "-c", "import sys, urllib.request as r; sys.exit(r.build_opener(r.ProxyHandler({})).open('http://127.0.0.1:5001/api?t=caps', timeout=4).status != 200)"]

# No USER instruction: like upstream, the image runs as root by default.
# FakeArr writes only to /tmp/nzb_files, which it creates at startup, so --user 99:100 works too.
#
# "python fakearr.py" always turns on the Werkzeug debugger, because debug=True is fixed in the code.
# "flask run" serves the same app, and FLASK_DEBUG=1 turns the debugger on.
# As PID 1, "flask run" ignores SIGTERM, so "docker stop" would kill it after 10 seconds. SIGINT stops it cleanly.
STOPSIGNAL SIGINT
CMD ["flask", "run", "--host", "0.0.0.0", "--port", "5001"]
