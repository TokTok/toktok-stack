# We need this for $(...) to work.
SHELL = bash

#######################################
# MyPy type checking

HASH := \#
PYTHON_PY_FILES := $(filter-out .ycm_extra_conf.py,$(shell git ls-files '*.py'))
PYTHON_BIN_FILES := $(shell git grep -l '^$(HASH)!/usr/bin/.*python3')
PYTHON_FILES := $(sort $(wildcard $(PYTHON_PY_FILES) $(PYTHON_BIN_FILES)))

MYPY_FLAGS :=				\
	--disallow-any-explicit		\
	--disallow-redefinition		\
	--extra-checks			\
	--color-output			\
	--strict

.PHONY: mypy

mypy: $(PYTHON_FILES:=.mypy)

%.mypy: %
	@echo "  MYPY  $<"
	@MYPYPATH="$(dir $<)" mypy $(MYPY_FLAGS) $<
