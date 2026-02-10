FROM ubuntu:22.04

# Accept build argument for auth token
ARG AUTH_TOKEN

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    jq \
    git \
    iputils-ping \
    libicu-dev \
    libkrb5-3 \
    zlib1g \
    libssl3 \
    lsb-release \
 && rm -rf /var/lib/apt/lists/*

# Create runner user
RUN useradd -m runner && usermod -aG sudo runner

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh


USER runner
WORKDIR /home/runner

# Install GitHub Actions runner using auth token from build arg
RUN curl -o actions-runner-linux-x64-2.321.0.tar.gz -L \
    -H "Authorization: Bearer ${AUTH_TOKEN}" \
    https://github.iu.edu/_services/pipelines/_apis/distributedtask/packagedownload/agent/linux-x64/2.321.0
RUN tar xzf ./actions-runner-linux-x64-2.321.0.tar.gz

ENTRYPOINT ["/entrypoint.sh"]
