#!/usr/bin/env python3
"""Compatibility entry for status-dashboard. Project config uses kimi-project-mcp.js."""
import os
import sys

HERE = os.path.dirname(os.path.realpath(__file__))
os.execvp("bash", ["bash", os.path.join(HERE, "server.sh")] + sys.argv[1:])
