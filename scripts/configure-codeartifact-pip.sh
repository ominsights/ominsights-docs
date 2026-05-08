#!/usr/bin/env bash
set -euo pipefail

DOMAIN="${CODEARTIFACT_DOMAIN:-ominsights}"
REPOSITORY="${CODEARTIFACT_REPOSITORY:-ominsights-python}"
DOMAIN_OWNER="${CODEARTIFACT_DOMAIN_OWNER:-119623945317}"
REGION="${AWS_REGION:-ap-south-1}"

aws sts get-caller-identity >/dev/null
aws codeartifact login \
  --tool pip \
  --domain "${DOMAIN}" \
  --domain-owner "${DOMAIN_OWNER}" \
  --repository "${REPOSITORY}" \
  --region "${REGION}"
