ARG BUILD_FROM
FROM $BUILD_FROM
RUN apk add --no-cache python3 py3-pip git jq tzdata \
    && python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir amazon-orders
COPY run.sh /run.sh
RUN chmod +x /run.sh
CMD ["/run.sh"]
