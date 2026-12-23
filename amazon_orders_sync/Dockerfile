FROM python:3.13-slim
# Use Debian's chromium (apt is known to work in this build) instead of `playwright install`.
RUN apt-get update \
    && apt-get install -y --no-install-recommends git jq ca-certificates tzdata chromium \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir "amazon-orders[browser]" \
    && test -x /usr/bin/chromium
ENV AMAZON_BROWSER_EXECUTABLE_PATH=/usr/bin/chromium
ENV AMAZON_AUTH_FORMS_CLASSES='["amazonauth.contrib.browser.playwright.PlaywrightAcicForm","amazonauth.contrib.browser.playwright.PlaywrightJSAuthForm"]'
COPY run.sh /run.sh
RUN chmod +x /run.sh
CMD ["/run.sh"]
