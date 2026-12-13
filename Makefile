LEAN ?= lean
PYTHON ?= python3
PAPERS := growing-width-sat hitting-set observation-width balanced-agreement queue-carpet which-logs

.PHONY: check lean examples storage agreement
check: lean examples

lean:
	@set -e; for proof in */lean/*.lean; do \
		echo "$$proof"; \
		$(LEAN) -DwarningAsError=true "$$proof"; \
	done

examples:
	@set -e; for dir in $(PAPERS); do \
		$(PYTHON) -I "$$dir/check.py"; \
	done

storage:
	cd abstract-storage/formal && lake build

agreement:
	cd balanced-agreement/formal && lake build
