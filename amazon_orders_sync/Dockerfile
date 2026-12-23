FROM python:3.13-slim
# Browsers must live outside $HOME: run.sh sets HOME=/data at runtime.
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/pw
RUN apt-get update \
    && apt-get install -y --no-install-recommends git jq ca-certificates tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir "amazon-orders[browser]" \
    && playwright install --with-deps chromium \
    && rm -rf /var/lib/apt/lists/*
COPY run.sh /run.sh
RUN chmod +x /run.sh
CMD ["/run.sh"]
