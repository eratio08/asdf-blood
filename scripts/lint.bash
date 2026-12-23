#!/usr/bin/env bash

set -euo pipefail

shellcheck --shell=bash --external-sources bin/* scripts/* tests/*
shfmt --language-dialect bash --diff bin/* lib/* scripts/* tests/*
