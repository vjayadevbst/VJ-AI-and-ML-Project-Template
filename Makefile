# ------------------------------------------------------------
# Detect OS
# ------------------------------------------------------------

UNAME_S := $(shell uname -s)

# ------------------------------------------------------------
# Platform-specific Python + Activate paths
# ------------------------------------------------------------

ifeq ($(UNAME_S), Linux)
	PYTHON := python3
	ACTIVATE := .venv/bin/activate
else ifeq ($(UNAME_S), Darwin)  # macOS
	PYTHON := python3
	ACTIVATE := .venv/bin/activate
else                            # Windows (Git Bash, CMD, PowerShell)
	PYTHON := "C:/Program Files/Python311/python.exe"
	ACTIVATE := .venv/Scripts/activate
endif

# ------------------------------------------------------------
# Targets
# ------------------------------------------------------------

.PHONY: venv install preprocess train evaluate retrain dashboard clean

venv:
	@echo "Detected OS: $(UNAME_S)"
	@echo "Using Python interpreter: $(PYTHON)"
	@if [ ! -d ".venv" ]; then \
		$(PYTHON) -m venv .venv && echo "Created virtualenv at .venv"; \
	else \
		echo ".venv already exists, skipping creation"; \
	fi

install: venv
	@echo "Installing dependencies..."
	. $(ACTIVATE) && python -m pip install --upgrade pip && python -m pip install -r requirements.txt
	@echo "Install complete."

preprocess:
	. $(ACTIVATE) && python -m src.preprocess

train:
	. $(ACTIVATE) && python -m src.hybrid_model

evaluate:
	. $(ACTIVATE) && python -m src.evaluate

retrain:
	. $(ACTIVATE) && python -m src.retrain_pipeline

dashboard:
	. $(ACTIVATE) && streamlit run src/dashboard/app.py

clean:
	rm -rf .venv
