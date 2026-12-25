#!/bin/bash
# Runs last. Its marker lets the healthcheck tell a complete build from a partial one.
touch /var/lib/mysql/.meridian_build_complete
