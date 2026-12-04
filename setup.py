from setuptools import find_packages, setup

setup(
    name="imagery-pipeline",
    version="1.0.0",
    description="Landsat scene-index pipeline: GCS -> Apache Beam/Dataflow -> BigQuery star schema",
    package_dir={"": "src"},
    packages=find_packages("src"),
    python_requires=">=3.10",
    install_requires=["apache-beam[gcp]>=2.60.0"],
    extras_require={
        "genai": ["google-genai>=1.0.0", "google-cloud-bigquery>=3.20"],
        "dev": ["pytest>=8", "ruff>=0.5"],
    },
)
