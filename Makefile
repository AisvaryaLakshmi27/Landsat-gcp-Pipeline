PROJECT ?= $(shell gcloud config get-value project 2>/dev/null)
REGION  ?= us-central1
DATASET ?= imagery
RAW     ?= $(PROJECT)-imagery-raw
TEMP    ?= $(PROJECT)-imagery-temp
DATE    := $(shell date +%Y%m%d)
SA      ?= imagery-dataflow@$(PROJECT).iam.gserviceaccount.com

.PHONY: install test lint sample run-local infra ingest run-dataflow views report

install:
	pip install -e ".[dev,genai]"

test:
	pytest -q

lint:
	ruff check src tests dags

sample:
	python -m imagery_pipeline.sample_data data/sample/landsat_sample.csv

run-local:
	python -m imagery_pipeline.pipeline --runner=DirectRunner \
	    --input=data/sample/landsat_sample.csv --sink=jsonl --output_prefix=out/local

infra:
	cd terraform && terraform init && terraform apply -var project_id=$(PROJECT)

ingest:
	python -m imagery_pipeline.ingest --project $(PROJECT) \
	    --dest gs://$(RAW)/landsat/$(DATE)/index.csv.gz

run-dataflow:
	python -m imagery_pipeline.pipeline --runner=DataflowRunner \
	    --project=$(PROJECT) --region=$(REGION) \
	    --temp_location=gs://$(TEMP)/tmp --staging_location=gs://$(TEMP)/staging \
	    --service_account_email=$(SA) --max_num_workers=4 \
	    --setup_file=./setup.py \
	    --input=gs://$(RAW)/landsat/$(DATE)/index.csv.gz \
	    --sink=bigquery --dataset=$(DATASET) \
	    --dead_letter_path=gs://$(RAW)/dead_letter

views:
	PROJECT=$(PROJECT) DATASET=$(DATASET) envsubst < sql/views.sql | bq query --use_legacy_sql=false --project_id=$(PROJECT)

report:
	python -m imagery_pipeline.genai_report --project $(PROJECT) --dataset $(DATASET)
