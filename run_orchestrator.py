#!/usr/bin/env python3
"""
Entry point to run the Orchestrator CLI.
Usage:
    python run_orchestrator.py --status
    python run_orchestrator.py --triage "1. Bug..."
    python run_orchestrator.py --pipeline
"""
import sys
from orchestrator.__main__ import main

if __name__ == "__main__":
    main()
