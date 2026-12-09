# Makefile for local development

ifdef in_jenkins
unexport interactive
else
export interactive := -it
endif


build:
	rm -rf dist
	uv build

install: build
	uv pip uninstall tapipy
	uv pip install dist/*.whl

# Sanity check a built wheel in a throwaway py3.12 env (no repo on sys.path).
check-wheel: build
	cd /tmp && uv run --isolated --no-project --python 3.12 --with $(CURDIR)/dist/*.whl \
		python -W error::DeprecationWarning -c "import tapipy.tapis, sys; print('ok', sys.version)"

# Token via env: UV_PUBLISH_TOKEN=pypi-... make publish
publish-test: build
	uv publish --publish-url https://test.pypi.org/legacy/ --check-url https://test.pypi.org/simple/

publish: build
	uv publish

test: build
	docker build -t tapis/tapipy-tests -f Dockerfile-tests .
	echo 'docker run -e base_url=https://tacc.develop.tapis.io -e username=****** -e password=****** $$interactive --rm  tapis/tapipy-tests'
	@docker run -e base_url=https://tacc.develop.tapis.io -e username=REPLACEUSERNAME -e password=REPLACEPASSWORD $$interactive --rm  tapis/tapipy-tests

pull_specs:
	python3 repo_spec_pull_script.py
	@echo ""
	@echo ""
	python3 repo_spec_creation_script.py