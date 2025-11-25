#!/usr/bin/env python3
"""
create_project_structure.py

Creates the folder structure and placeholder files for the "lagSnese" project.
Idempotent: safe to run multiple times.
"""

import json
from pathlib import Path
import textwrap

PROJECT_NAME = "lagSnese"
ROOT = Path.cwd() / PROJECT_NAME

# Directories to create
DIRS = [
    "data/raw",
    "data/processed",
    "src",
    "src/utils",
    "models",
    "reports",
    "configs",
    "logs",
    "artifacts",
    "backup_files",
    ".streamlit",
]

# Notebook placeholders under src/utils
NOTEBOOKS = [
    "preprocess.ipynb",
    "feature_engineering.ipynb",
    "hybrid_model.ipynb",
    "anomaly_detection.ipynb",
    "meta_stacking.ipynb",
    "interpretability.ipynb",
    "evaluate.ipynb",
    "retrain_pipeline.ipynb",
    "dashboard_app.ipynb",
]

# Files to create with simple starter content
FILES = {
    "README.md": f"# {PROJECT_NAME}\n\nRevenue Recognition Shipment Delay Prediction — Hybrid Finance Risk Analytics.\n\n## Overview\nThis project predicts shipment delays that impact quarterly revenue recognition.\n",
    "requirements.txt": textwrap.dedent(
        """\
        numpy
        pandas
        scikit-learn
        lightgbm
        catboost
        pytorch-tabnet
        shap
        lime
        evidently
        matplotlib
        seaborn
        joblib
        """
    ),
    "Makefile": textwrap.dedent(
        """\
        .PHONY: venv install preprocess train evaluate retrain dashboard

        venv:
        \tpython3 -m venv .venv
        \t@echo "Created virtualenv at .venv"

        install: venv
        \t. .venv/bin/activate && pip install -r requirements.txt

        preprocess:
        \tpython -m src.preprocess

        train:
        \tpython -m src.hybrid_model

        evaluate:
        \tpython -m src.evaluate

        retrain:
        \tpython -m src.retrain_pipeline

        dashboard:
        \tstreamlit run src/dashboard/app.py
        """
    ),
    "models/model_metrics.json": json.dumps(
        {
            "auc": None,
            "f1": None,
            "precision": None,
            "recall": None,
            "notes": "Metrics will be written here after training."
        },
        indent=4
    ),
    ".streamlit/config.toml": textwrap.dedent(
        """\
        [server]
        headless = true
        port = 8501
        enableCORS = false
        """
    ),
    "src/__init__.py": "# src package",
    "src/preprocess.py": textwrap.dedent(
        """\
        \"\"\"Entry point for preprocessing pipeline (placeholder).\"\"\"
        import logging

        def main():
            logging.basicConfig(level=logging.INFO)
            logging.info("Run preprocessing pipeline (implement me).")

        if __name__ == '__main__':
            main()
        """
    ),
    "src/feature_engineering.py": "# Implement feature engineering functions here",
    "src/hybrid_model.py": textwrap.dedent(
        "# Train LightGBM/CatBoost/TabNet and stack with ElasticNet meta-learner\n\nif __name__ == '__main__':\n    print('Implement training pipeline')\n"
    ),
    "src/anomaly_detection.py": "# Implement IsolationForest and Autoencoder training here",
    "src/meta_stacking.py": "# Implement stacking / calibration (ElasticNet) here",
    "src/interpretability.py": "# Implement SHAP and LIME wrappers here",
    "src/evaluate.py": textwrap.dedent(
        """\
        # Evaluate models and write model_metrics.json
        if __name__ == '__main__':
            print("Implement evaluation steps")
        """
    ),
    "src/retrain_pipeline.py": "# Implement retraining & drift check workflow here",
    "src/dashboard/app.py": textwrap.dedent(
        """\
        # Streamlit dashboard placeholder
        import streamlit as st

        def main():
            st.title("lagSnese: Shipment Delay Risk Dashboard")
            st.write("Dashboard under construction")

        if __name__ == '__main__':
            main()
        """
    ),
}

def create_dirs(root: Path, dirs):
    for d in dirs:
        p = root / d
        p.mkdir(parents=True, exist_ok=True)
        # Create .gitkeep to ensure empty dirs are tracked if desired
        gitkeep = p / ".gitkeep"
        if not gitkeep.exists():
            gitkeep.write_text("")

def create_files(root: Path, files):
    for rel, content in files.items():
        p = root / rel
        if not p.parent.exists():
            p.parent.mkdir(parents=True, exist_ok=True)
        if not p.exists():
            if isinstance(content, (dict, list)):
                text = json.dumps(content, indent=4)
                p.write_text(text)
            else:
                p.write_text(content)
        else:
            # don't overwrite existing files; append a comment line for traceability
            with p.open("a", encoding="utf-8") as fh:
                fh.write("\n\n# (placeholder already existed)")

def create_notebooks(root: Path, notebook_dir: str, notebooks: list):
    nb_template = {
        "cells": [],
        "metadata": {},
        "nbformat": 4,
        "nbformat_minor": 5
    }
    nb_root = root / notebook_dir
    nb_root.mkdir(parents=True, exist_ok=True)
    for nb in notebooks:
        nb_path = nb_root / nb
        if not nb_path.exists():
            nb_path.write_text(json.dumps(nb_template, indent=2))

def main():
    print(f"Creating project skeleton at: {ROOT}")
    ROOT.mkdir(parents=True, exist_ok=True)

    # Create directories
    create_dirs(ROOT, DIRS)

    # Create files
    create_files(ROOT, FILES)

    # Create notebooks under src/utils
    create_notebooks(ROOT, "src/utils", NOTEBOOKS)

    print("Done. Created directories and placeholder files.")
    print(f"Open {ROOT} to inspect the project structure.")

if __name__ == "__main__":
    main()
