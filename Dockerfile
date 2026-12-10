# Reproducible CPU image for the tests, evaluation and offline (video/image) detection.
# The webcam and the voice are not available inside a container; run those on the host.
FROM python:3.11-slim

# Libraries OpenCV needs at runtime
RUN apt-get update && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt .
# CPU build of PyTorch first (the default Linux wheel on PyPI is the large CUDA build),
# then the remaining pinned requirements.
RUN pip install --no-cache-dir torch==2.14.1 torchvision==0.29.1 --index-url https://download.pytorch.org/whl/cpu \
    && pip install --no-cache-dir -r requirements.txt

COPY src ./src
COPY scripts ./scripts
COPY configs ./configs
COPY tests ./tests

# Default: the unit tests for the alert rules (no camera, model or data needed).
CMD ["python", "-m", "unittest", "discover", "-s", "tests", "-v"]
