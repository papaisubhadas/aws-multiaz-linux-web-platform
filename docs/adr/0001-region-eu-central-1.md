# ADR 0001: Use eu-central-1 (Frankfurt) as the primary region

Status: accepted

## Context
The portfolio targets employers in Germany. Frankfurt has three availability zones, which the
Kubernetes project needs. Data residency in the EU is a common requirement for German teams.

## Options considered
- ap-south-1 (Mumbai): closest to the author, usually cheaper.
- eu-central-1 (Frankfurt): three AZs, EU data residency, relevant to the target market.

## Decision
Use eu-central-1. Use eu-west-1 (Ireland) as the optional disaster-recovery region so data
stays in the EU.

## Consequences
- Prices differ from Mumbai and must be checked in the AWS Pricing Calculator.
- Console and SSM sessions from India have higher latency. Acceptable for a lab.
