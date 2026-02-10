# Self-Hosted GitHub Actions Runners

This repository contains a Docker-based setup for running self-hosted GitHub Actions runners on GitHub Enterprise Server (github.iu.edu).

## Overview

This project provides a containerized solution to deploy multiple self-hosted GitHub Actions runners for your organization. Each runner is configured to automatically register with your GitHub Enterprise organization and process workflow jobs.

## Components

- [Dockerfile](Dockerfile) - Ubuntu 22.04-based image with GitHub Actions runner 2.321.0
- [docker-compose.yaml](docker-compose.yaml) - Multi-runner orchestration configuration
- [entrypoint.sh](entrypoint.sh) - Runner configuration and lifecycle management script
- [.env](.env) - Environment variables and credentials (not tracked in git)

## Prerequisites

- Docker and Docker Compose installed
- GitHub Enterprise Server access (github.iu.edu)
- Organization admin access to generate Personal Access Tokens (PAT)
- PAT with `admin:org` scope for runner registration

## Setup Instructions

### 1. Clone the Repository

```bash
git clone <repository-url>
cd self-hosted-runners-7710
```

### 2. Configure Environment Variables

Create or update the `.env` file with your organization details:

```bash
# Organization name on GitHub Enterprise
ORG_A=your-org-name

# Personal Access Token with admin:org scope (required for runner registration)
ORG_A_PAT=your_pat_token_here

# JWT token for downloading GitHub Actions runner package from GHE
# This token is used during Docker build to authenticate the runner download
AUTH_TOKEN=your_jwt_token_here
```

**IMPORTANT**: Never commit the `.env` file to version control. It contains sensitive credentials and is already included in `.gitignore`.

#### Getting the AUTH_TOKEN

The `AUTH_TOKEN` is a JWT token required to download the GitHub Actions runner package from your GitHub Enterprise instance. To obtain this token:

1. Navigate to your GHE instance's package download endpoint
2. The token should have the `ActionsRuntime.PackageDownload` scope
3. JWT tokens typically expire after a few hours (check the `exp` claim)
4. If builds fail with authentication errors, you may need to refresh this token

### 3. Build the Docker Image

The Dockerfile uses the `AUTH_TOKEN` from your `.env` file as a build argument to authenticate when downloading the GitHub Actions runner package.

```bash
# Build all runner images
docker-compose build

# Or build a specific runner
docker-compose build orga-runner1
```

**Note**: If the `AUTH_TOKEN` expires, you'll need to update it in the `.env` file and rebuild the images.

### 4. Start the Runners

```bash
# Start all runners in detached mode
docker-compose up -d

# View logs
docker-compose logs -f

# Check status
docker-compose ps
```

### 5. Verify Runners

Go to your GitHub Enterprise organization settings:
```
https://github.iu.edu/organizations/YOUR-ORG/settings/actions/runners
```

You should see the runners listed as online with the label `gizmo`.

## Configuration

### Runner Settings

Each runner is configured in the [docker-compose.yaml](docker-compose.yaml) with the following environment variables:

- `ORG` - GitHub organization name
- `RUNNER_NAME` - Unique name for the runner instance
- `GITHUB_PAT` - Personal Access Token for authentication
- `GHE_HOST` - GitHub Enterprise hostname (github.iu.edu)

### Adding More Runners

To add additional runners, add a new service in [docker-compose.yaml](docker-compose.yaml):

```yaml
orga-runner3:
  build:
    context: .
    args:
      AUTH_TOKEN: ${AUTH_TOKEN}
  image: self-hosted-runners/orga-runner3
  environment:
    ORG: ${ORG_A}
    RUNNER_NAME: orga-runner-3
    GITHUB_PAT: ${ORG_A_PAT}
    GHE_HOST: github.iu.edu
```

**Note**: The `build` section must include the `AUTH_TOKEN` build argument for the runner package download to work.

### Runner Labels

Runners are automatically tagged with the `gizmo` label. To use these runners in your workflows:

```yaml
jobs:
  build:
    runs-on: [self-hosted, gizmo]
    steps:
      - uses: actions/checkout@v3
      - run: echo "Running on self-hosted runner"
```

## Management

### Stop Runners

```bash
# Stop all runners
docker-compose down

# Stop specific runner
docker-compose stop orga-runner1
```

### Restart Runners

```bash
# Restart all runners
docker-compose restart

# Restart specific runner
docker-compose restart orga-runner1
```

### View Logs

```bash
# All runners
docker-compose logs -f

# Specific runner
docker-compose logs -f orga-runner1
```

### Update Runner Version

To update to a newer GitHub Actions runner version:

1. Update the version number in [Dockerfile](Dockerfile#L27) (in the curl URL)
2. Ensure your `AUTH_TOKEN` in `.env` is valid (not expired)
3. Rebuild the image: `docker-compose build`
4. Restart the runners: `docker-compose up -d`

## How It Works

1. **Build Phase**:
   - Docker reads the `AUTH_TOKEN` from `.env` as a build argument
   - Uses the token to authenticate and download the GitHub Actions runner package from GHE
   - Builds an Ubuntu 22.04 image with necessary dependencies and the runner binary
2. **Startup**: The [entrypoint.sh](entrypoint.sh) script executes on container start
3. **Registration**: Script fetches a registration token from GitHub Enterprise API using the PAT
4. **Configuration**: Runner configures itself with the organization URL and registration token
5. **Execution**: Runner starts and listens for workflow jobs
6. **Cleanup**: On shutdown, the runner automatically deregisters itself

## Security Considerations

- The `.env` file contains sensitive credentials and should never be committed
- PAT tokens should be rotated regularly
- Runners have access to your organization's code - ensure proper security controls
- Consider using runner groups to limit which repositories can use these runners
- Review runner activity logs regularly

## Troubleshooting

### Runner Not Appearing in GitHub

1. Check logs: `docker-compose logs orga-runner1`
2. Verify PAT has correct permissions
3. Ensure organization name is correct
4. Check network connectivity to github.iu.edu

### Runner Authentication Errors

- Verify PAT is valid and not expired
- Ensure PAT has `admin:org` scope
- Check that the GHE_HOST is correct

### Build Fails to Download Runner Package

- Verify `AUTH_TOKEN` in `.env` is present and valid
- JWT tokens expire - check the `exp` claim (typically valid for a few hours)
- Get a fresh token from your GHE instance and update `.env`
- Rebuild after updating the token: `docker-compose build --no-cache`

### Runner Crashes or Exits

- Check Docker logs for error messages
- Verify all required environment variables are set
- Ensure sufficient system resources (CPU, memory, disk)

## Maintenance

- Monitor runner status in GitHub Enterprise settings
- Keep Docker images updated with security patches
- Regularly update the GitHub Actions runner version
- Review and rotate PAT tokens periodically

## License

This project is configured for use with Indiana University's GitHub Enterprise instance.
