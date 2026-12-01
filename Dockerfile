FROM ruby:4.0.10-alpine AS base
WORKDIR /app
ENV BUNDLE_WITHOUT=development BUNDLE_PATH=/app/vendor/bundle BUNDLE_BIN=/app/vendor/bundle/bin BUNDLE_DEPLOYMENT=1

FROM base AS build
RUN apk add --no-cache git build-base ruby-dev linux-headers
COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/bundler/gems/*/.git
COPY . .

FROM base
COPY --from=build /app /app
RUN addgroup app && \
    adduser app --home /app --shell /bin/bash --ingroup app --disabled-password && \
    mkdir -p /app/db && \
    chown -R app:app /app
USER app
VOLUME /app/db
ENV DB_PATH=/app/db/messages.db
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=45s --retries=3 \
  CMD wget -q -O - "http://127.0.0.1:${HEALTHCHECK_PORT:-8080}/healthz" | grep -q ok
CMD ["bundle", "exec", "ruby", "main.rb"]
