# Cinder API Client

Python async API client wrapper for the Cinder API.

## Features

- Async/await support
- Type-safe request/response models using Pydantic
- Automatic request/response validation
- Authentication handling

## Installation

### From Git Repository

```bash
# Using pip
pip install git+https://github.com/roverdotcom/cinder.git

# Using uv
uv pip install git+https://github.com/roverdotcom/cinder.git
```

### From Local Path (Development)

```bash
# Using pip
pip install -e /path/to/cinder

# Using uv
uv pip install -e /path/to/cinder
```

### In Django

Add to your `requirements.txt`:

```txt
cinder @ git+https://github.com/roverdotcom/cinder.git@master
```

Or with uv in `pyproject.toml`:

```toml
[project]
dependencies = [
    "cinder @ git+https://github.com/roverdotcom/cinder.git",
]
```

## Configuration

### Environment Variables

The client can be configured using environment variables:

```bash
export CINDER_API_URL="https://rover-staging.cinderapp.com"
export CINDER_API_TOKEN="XXXXXXXXXXXXXX"
```

### Django Settings

Add to settings:

```python
# Cinder API Configuration
CINDER_API_URL = os.environ.get("CINDER_API_URL")
CINDER_API_TOKEN = os.environ.get("CINDER_API_TOKEN")
```

## Usage

**Note**: Sync vs Async

For its first few steps into the real world, this library offers both sync
and async variants. Some of the sync code is the LLM-generated version of
the other, and vice versa, as the code is quite boilerplate-ish.

However, as we move forward with this, keep in mind that some day one of
them might be dropped (and probably should, to reduce overhead), while the
other will get more updates and new features.

### Synchronous Usage

```python
from cinder import SyncCinderClient

# Basic usage
with SyncCinderClient(
    base_url="https://rover-staging.cinderapp.com/",
    token="XXXXXXXXX"
) as client:
    # Get graph schema
    schema = client.get_graph_schema()
    print(f"Found {len(schema.entity_schemas)} entity schemas")

    # List decisions
    decisions = client.list_decisions(limit=10)
    print(f"Found {decisions.total} decisions")

    # Get specific decision
    decision = client.get_decision("decision-id")
    print(f"Decision: {decision.id}")
```

### Synchronous with Environment Variables

```python
from cinder import get_sync_client

# Reads from CINDER_API_URL and CINDER_API_TOKEN env vars
client = get_sync_client()

with client:
    schema = client.get_graph_schema()
    print(schema.model_dump_json(indent=2))
```

### Async Usage

```python
import asyncio
from cinder import CinderClient

async def main():
    async with CinderClient(
        base_url="https://rover-staging.cinderapp.com/",
        token="XXXXXXXXX"
    ) as client:
        # Get graph schema
        schema = await client.get_graph_schema()
        print(f"Found {len(schema.entity_schemas)} entity schemas")

        # List decisions
        decisions = await client.list_decisions(limit=10)
        print(f"Found {decisions.total} decisions")

asyncio.run(main())
```

### Client Methods

#### Reports

- `create_report(report: CreateReportSchema) -> Report`
- `list_reports(limit, offset, **filters) -> PagedReport`

#### Graph Schema

- `get_graph_schema() -> SchemaResponse`

#### Generic

- `request(method: str, path: str, **kwargs) -> httpx.Response`

## Development

### Setup

This covers the `uv` setup, alternatively you can use requirements.txt and
the environment manager of your choice.

```bash
# Clone the repository
git clone https://github.com/roverdotcom/cinder.git
cd cinder

uv sync --frozen
```

### Code Quality

```bash
# Run linter
make lint

# Format code
make format

# Run all checks (linting + format check)
make check
```

### Running Tests

```bash
# Run all tests
make test

# Run with verbose output
make test-verbose

# Run with coverage report
make test-coverage
```

### Regenerating Models

When the OpenAPI spec changes:

```bash
make fetch-spec          # download the v1 and v2 specs from rover.cinderapp.com into static/
make regenerate-models   # merge them and regenerate src/cinder/generated/
```

`scripts/merge_specs.py` merges the two specs into one module. A schema both specs define identically is kept once; if they differ, the v1 one gets a `V1` suffix. `static/spec_overrides.json` corrects the spec where the API disagrees with it, and `static/model_aliases.py` keeps the names of renamed models importable.

### Generate Requirements File

```bash
# Generate requirements.txt from uv.lock
make requirements
```
