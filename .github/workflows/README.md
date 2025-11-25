on:
  push:
    branches:
      - main
    paths:
      - '**/*.py'
      - 'Dockerfile'
      - 'requirements.txt'
      - 'README.md'
      - '.github/workflows/hf-deploy.yml'
