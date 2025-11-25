# syntax=docker/dockerfile:1.6

# ------------------------------------------------------
# STAGE 1 — BUILDER
# ------------------------------------------------------
FROM python:3.11-slim AS builder

WORKDIR /builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libopenblas-dev \
    libomp-dev \
    python3-dev \
    git \
    && rm -rf /var/lib/apt/lists/*


RUN pip install --upgrade pip wheel setuptools

COPY requirements.txt .

RUN --mount=type=cache,target=/root/.cache/pip \
    pip install --no-cache-dir -r requirements.txt

# ------------------------------------------------------
# STAGE 2 — RUNTIME
# ------------------------------------------------------
FROM python:3.11-slim AS runtime

WORKDIR /app

# Load variables from build-args (provided by template generator)
ENV STREAMLIT_ENTRYPOINT=src/dashboard/app.py
ENV STREAMLIT_PORT=7860

ENV PORT=$STREAMLIT_PORT
ENV STREAMLIT_SERVER_PORT=$STREAMLIT_PORT
ENV STREAMLIT_SERVER_HEADLESS=true
ENV STREAMLIT_BROWSER_GATHER_USAGE_STATS=false

ENV OMP_NUM_THREADS=4
ENV OPENBLAS_NUM_THREADS=4

RUN apt-get update && apt-get install -y --no-install-recommends \
    libopenblas0 \
    libomp5 \
    curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin

COPY src ./src
COPY configs ./configs
COPY models ./models

EXPOSE $STREAMLIT_PORT

CMD ["sh", "-c", "streamlit run ${STREAMLIT_ENTRYPOINT} --server.port=${PORT} --server.address=0.0.0.0"]
