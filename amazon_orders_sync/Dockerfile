FROM python:3.13-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends git jq ca-certificates tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir amazon-orders
COPY run.sh /run.sh
RUN chmod +x /run.sh
CMD ["/run.sh"]
