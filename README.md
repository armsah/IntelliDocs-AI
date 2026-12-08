# IntelliDocs AI

**Azure-based intelligent document processing with human review, durable workflows, and auditable decisions.**

IntelliDocs AI is a .NET reference implementation for processing business documents such as invoices, purchase orders, delivery notes, contracts, and forms. It combines Azure AI Document Intelligence with explicit business rules, PostgreSQL workflow state, Azure Service Bus, and a Blazor review portal.

The project focuses on the engineering around AI extraction: deciding when results can be trusted, recovering from failures, protecting access to documents, and giving people a way to resolve uncertain cases. It is a **production-oriented reference architecture**, not a fully validated production deployment.

## What it does

- Accepts documents through an ASP.NET Core API and stores originals in Azure Blob Storage.
- Uses Azure AI Document Intelligence for classification, OCR, and structured extraction.
- Applies deterministic confidence and business-validation rules before accepting results.
- Routes uncertain documents to a Blazor portal for authenticated human review and corrections.
- Tracks processing state in PostgreSQL and uses Service Bus for durable asynchronous work, retries, and dead-letter handling.
- Includes Microsoft Entra ID integration, managed identity, Terraform infrastructure definitions, and OpenTelemetry instrumentation.

The central rule is straightforward: **AI suggests a result; application policy decides whether to accept it; people review the exceptions.**

## Architecture

~~~mermaid
flowchart LR
    Client[Client] --> API[ASP.NET Core API]
    API --> Blob[Blob Storage]
    API --> DB[(PostgreSQL)]
    Blob --> EG[Event Grid]
    EG --> SB[Service Bus]
    SB --> Worker[.NET Worker]
    Worker --> AI[Azure AI Document Intelligence]
    Worker --> DB
    Worker --> Policy{Confidence and validation}
    Policy -->|Accepted| Output[Downstream processing]
    Policy -->|Needs review| Review[Blazor review portal]
    Review --> DB
    Review --> Output
~~~

Event Grid is used for notifications, while Service Bus manages durable processing. PostgreSQL is the source of truth for document state rather than the queue. The worker uses explicit message settlement and bounded concurrency; failed work can be retried, dead-lettered, and re-driven.

The Terraform reference architecture also covers identity, Key Vault, private networking, Azure Container Apps, and Azure Monitor. Front Door and API Management appear in the broader target architecture but are not presented here as locally deployed dependencies.

See the [architecture notes](docs/architecture/c4-container.md), [processing sequence](docs/architecture/processing-sequence.md), and [state machine](docs/architecture/state-machine.md) for more detail.

## Technology

| Concern | Technology |
| --- | --- |
| API and worker | ASP.NET Core / .NET |
| Document analysis | Azure AI Document Intelligence |
| Queueing | Azure Service Bus |
| Storage | Azure Blob Storage |
| Workflow state | PostgreSQL |
| Human review | Blazor |
| Authentication | Microsoft Entra ID |
| Secrets and Azure access | Azure Key Vault, managed identity |
| Infrastructure | Terraform, Azure Container Apps |
| Telemetry | OpenTelemetry, Application Insights, Azure Monitor |
| Evaluation | .NET tests, Python / pytest |

## Confidence and human review

Extracted data is not accepted solely because a model returns a high confidence score. The application combines model output with deterministic checks and routes uncertain or invalid results to a reviewer.

The demonstrated acceptance threshold is **0.90**. It is a project policy setting, not a universal accuracy target. Reviewers can correct extracted information and record a decision under their authenticated identity.

The initial structured-extraction focus is invoices, purchase orders, and delivery notes. Contracts and forms are included in classification and layout-oriented workflows. For document-type details, see the [product scope](docs/product/document-types.md) and [confidence policy](docs/product/confidence-policy.md).

## Run locally

### Prerequisites

- .NET SDK compatible with the solution
- Docker with Docker Compose
- Python with the evaluation dependencies, for evaluation tests
- Terraform, for infrastructure validation

Azure credentials and deployed services are needed for operations that call Azure. The Docker Compose stack supplies local **PostgreSQL and Azurite**, not a complete offline replacement for Azure Service Bus or Document Intelligence.

Start local dependencies:

~~~powershell
docker compose up -d
~~~

Run the API from the repository root:

~~~powershell
$env:ASPNETCORE_ENVIRONMENT = "Development"
$env:ASPNETCORE_URLS = "http://127.0.0.1:5000"

dotnet run `
    --project ".\src\IntelliDocs.Api\IntelliDocs.Api.csproj" `
    --no-launch-profile
~~~

Check its health endpoint:

~~~powershell
Invoke-WebRequest -Uri "http://127.0.0.1:5000/health" -UseBasicParsing
~~~

The health endpoint responds independently of Entra authentication; application endpoints remain protected. Running the API also requires the connection strings and settings used in `src/IntelliDocs.Api/appsettings*.json`. Configure these for your environment before starting the service.

To stop local dependencies:

~~~powershell
docker compose down
~~~

Do not remove Compose volumes unless you intend to delete local data.

## Tests and verification

The repository records these results from its final project checkpoint; they have **not** been rerun as part of this README cleanup.

| Check | Recorded result |
| --- | --- |
| .NET regression tests | 65 passed |
| Python evaluation tests | 21 passed |
| Terraform formatting and validation | Passed |
| API health check | HTTP 200 |
| Local health-endpoint reliability probe | 520/520 requests succeeded |

Run the existing verification script from the repository root:

~~~powershell
.\scripts\p12\verify.ps1
~~~

The script builds the solution without restoring packages, runs .NET and Python tests, checks Terraform formatting/validation, and checks Git whitespace. Restore dependencies and initialize the Terraform working directory beforehand as needed.

The reliability probe is a **local health-endpoint test**, not a production throughput or capacity benchmark. Results and limitations are documented in the [quality regression](docs/evidence/p12/quality-regression.md) and [load-test report](docs/evidence/p12/load-test.md).

## Security and operations

The implementation and infrastructure definitions address several production concerns:

- Entra-based API and review-portal authentication, with authorization tied to the signed-in user.
- Managed identities and Key Vault integration for Azure-hosted workloads.
- A private-networking reference design with Private Endpoints and Private DNS.
- Message retries, dead-lettering, and controlled re-drive with PostgreSQL state checks.
- OpenTelemetry traces and metrics, with bounded telemetry attributes that avoid document contents and personal identifiers.

These controls are not all proven in a single end-to-end live Azure environment. In particular, final federation and consent, private DNS routing, deployed telemetry ingestion, and production-scale performance remain deployment-specific verification tasks.

The full Terraform topology is more expensive than a small portfolio demonstration, especially where **Service Bus Premium and Private Endpoints** are required. Review an Azure cost estimate and the Terraform plan before provisioning resources.

## Repository guide

| Path | Contents |
| --- | --- |
| [`src/`](src/) | API, worker, core logic, infrastructure adapters, and review portal |
| [`tests/`](tests/) | .NET unit and integration tests |
| [`evaluation/`](evaluation/) | Python document-quality evaluation and synthetic datasets |
| [`infra/terraform/`](infra/terraform/) | Azure reference infrastructure |
| [`docs/architecture/`](docs/architecture/) | Context, containers, processing sequence, and state machine |
| [`docs/product/`](docs/product/) | Product scope, document types, confidence, and retention policies |
| [`docs/adr/`](docs/adr/) | Architecture decisions |
| [`docs/evidence/`](docs/evidence/) | Implementation checkpoints, test results, and operational evidence |
| [`samples/`](samples/) | Synthetic sample documents |
| [`scripts/p12/`](scripts/p12/) | Verification, reliability, and regression scripts |

For a guided demonstration, start with the [demo runbook](docs/evidence/p12/demo-runbook.md). The [failure-recovery notes](docs/evidence/p12/failure-recovery.md), [identity evidence](docs/evidence/p9/identity.md), [network design](docs/evidence/p10/network.md), and [observability evidence](docs/evidence/p11/observability.md) cover the main operational decisions.

## Scope and limitations

IntelliDocs AI is intended to demonstrate reliable document-processing design, not perfect extraction or unattended approval. It does not claim calibrated production accuracy across every document type or language, automated model retraining, or full production SLO attainment.

Some earlier milestones include live Azure and Document Intelligence evidence. Later security, networking, and observability work is supported primarily by implementation, tests, Terraform validation, and design evidence rather than a complete live production-topology deployment.

The distinction matters: **validated code and infrastructure definitions are not the same as a fully exercised production environment.**

The project is suitable as a technical reference, an interview walkthrough, or a starting point for further deployment and hardening.

## License

See [LICENSE](LICENSE).
