# Mentorship Context - Data Engineering Journey

## Student Profile
**Name:** Aman
**Current Role:** Solo Data Engineer
**Current Salary:** CAD $200K
**Target:** USD $350K (Senior/Staff Data Engineer)

## Background & Current Situation
- **Only data engineer** at current company - learning on the job
- No formal mentorship or data engineering team
- Started by following Udemy tutorials and copying patterns
- Has autonomy to make decisions but lacks deep understanding of fundamentals
- Wants to transition from "copying code" to "architecting systems"
- Goal: Design architectures and lead teams with confidence

## Knowledge Gaps Identified
1. **Fundamentals:**
   - Incremental processing patterns (currently doing full refreshes)
   - Data modeling (dimensional modeling, SCD)
   - Idempotency and error handling
   - Cost optimization strategies
   - Data quality frameworks

2. **Architectural Thinking:**
   - Evaluating trade-offs between patterns
   - Choosing right architecture for specific use cases
   - Documenting decisions (ADRs)
   - Thinking about scale (what breaks at 10x, 100x?)

3. **Production Practices:**
   - Testing data pipelines
   - Monitoring and observability
   - Orchestration (Airflow/Prefect)
   - CI/CD for data

## Current Project: Vancouver Crime Data Pipeline
**Repository:** `/Users/tagspecialist/Work/Portfolio/Vancouver_Crime_Data`

**Architecture:** Medallion (Bronze → Silver → Gold)
- **Bronze:** Raw CSV loaded to BigQuery
- **Silver:** Cleaned data with UTM → Lat/Long conversion (Python)
- **Gold:** Analytics-ready with geospatial features (SQL)

**Current Limitations:**
- ❌ Full refresh (no incremental processing)
- ❌ Not idempotent
- ❌ No data quality tests
- ❌ No monitoring/alerting
- ❌ Manual execution (no orchestration)
- ❌ No error handling
- ⚠️ Stored in BigQuery but could be optimized with external tables for Bronze

**Honest Assessment from Student:**
- Chose medallion architecture from Udemy tutorial
- Didn't know it was called "medallion architecture"
- Previously transformed in Python without storing raw data
- Understands queryability benefits but not full trade-offs
- Correctly identified Python needed for UTM conversion (SQL can't do it)
- Recognizes cost issue with hourly runs (would reprocess everything)

## Learning Concepts Covered

### Architecture Patterns Discussed
1. **Medallion Architecture** - Progressive refinement (what they're using)
2. **Lambda Architecture** - Batch + streaming for real-time analytics
3. **Kappa Architecture** - Everything as a stream
4. **Data Mesh** - Decentralized ownership
5. **ETL vs ELT** - Transform location decision

### Key Concepts Explained
- **Incremental Processing:** Only process new/changed data
- **Idempotency:** Running pipeline 2x = same result as 1x
- **Watermarking:** Track processing progress
- **Partitioning:** Organize data by time for efficiency
- **Merge vs Append:** Update existing vs add new rows
- **Architecture Decision Records (ADRs):** Document the "why" behind choices

### Critical Thinking Questions Asked
1. Why store Bronze in BigQuery vs just GCS?
2. Could this be done in pure SQL? (No - UTM conversion needs Python)
3. What breaks if pipeline runs hourly? (Cost - reprocesses everything)

## 6-Month Roadmap

### Month 1-2: Fix Foundation
**Focus:** Data Engineering Fundamentals
- [ ] Refactor Vancouver pipeline to be incremental
- [ ] Implement idempotency
- [ ] Add BigQuery partitioning/clustering to Gold layer
- [ ] Document with ADRs and architecture diagrams
- [ ] Read: "Fundamentals of Data Engineering" (Reis & Housley)
- [ ] Study: BigQuery partitioning docs, dbt
- [ ] Deliverable: Blog post on incremental pipelines

### Month 3-4: Production-Grade Systems
**Focus:** Testing, Monitoring, Orchestration
- [ ] Add data quality tests (Great Expectations or dbt)
- [ ] Implement monitoring and alerting
- [ ] Add orchestration (Airflow/Prefect)
- [ ] Build error handling (retries, dead letter queues)
- [ ] New project: Real-time streaming pipeline (Pub/Sub → Dataflow)
- [ ] Deliverable: Production-ready GitHub portfolio

### Month 5-6: Architecture & Leadership
**Focus:** System Design & Communication
- [ ] Propose data platform roadmap at current job
- [ ] Write ADRs for all past decisions
- [ ] Create architecture diagrams for all systems
- [ ] Build end-to-end ML pipeline project
- [ ] Practice system design interviews
- [ ] Build "brag document" with impact stories
- [ ] Deliverable: Interview-ready portfolio and narrative

## Mentorship Approach

### How to Work Together
1. **Always explain the "why"** - not just code, but reasoning
2. **Ask critical thinking questions** - help discover solutions
3. **Focus on fundamentals** - build strong foundation
4. **Code review mindset** - point out improvements for scale/maintainability
5. **Connect to career goals** - show how each skill maps to senior/staff level

### Communication Style
- Honest, direct feedback
- Encourage transparency about knowledge gaps
- No judgment for "just copying from tutorials" - that's how we all start
- Focus on transforming "it works" into "production-grade"
- Think like an architect, not just a coder

## Next Session Instructions

**When starting a new conversation, ask Claude to:**
1. Read this file: `.claude/mentorship_context.md`
2. Continue mentorship role with context of our journey
3. Pick up where we left off

**Example opening message:**
> "Hey Claude, please read `.claude/mentorship_context.md` to understand our mentorship relationship and my learning journey. I'm ready to continue working on [specific topic]."

## Status & Recent Work

### Last Session (2026-01-05)
**Topics Covered:**
- Architectural patterns (Medallion, Lambda, Kappa, Data Mesh)
- Incremental processing concepts
- Critical thinking about Vancouver pipeline
- ADR documentation framework
- 6-month roadmap created

**Immediate Next Steps Agreed:**
1. Answer questions about current work pipelines
2. Make Vancouver pipeline incremental (work together)
3. Start documenting decisions with ADRs

**Student Response:** "I will work on this"

---

**Last Updated:** 2026-01-05
**Status:** Active mentorship, ready to tackle incremental processing next
