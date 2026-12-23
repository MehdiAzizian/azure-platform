# Stage 1: install the Python libraries
FROM python:3.13-slim AS build
WORKDIR /app
COPY requirements.txt .
RUN python -m venv /venv && /venv/bin/pip install --no-cache-dir -r requirements.txt


# Stage 2: the final image, only what the app needs to run
FROM python:3.13-slim
WORKDIR /app
COPY --from=build /venv /venv
COPY main.py .
ENV PATH="/venv/bin:$PATH"


# OpenTelemetry stays off until there is a collector to receive the data
ENV OTEL_SDK_DISABLED=true
# Run as a normal user, not root
USER 10001
EXPOSE 8000
CMD ["opentelemetry-instrument", "uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]