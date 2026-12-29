---
name: okr-writer
description: Drafts, refines, and audits Objectives and Key Results (OKRs) using outcome-based and SMART principles. Run when the user asks to write OKRs, structure quarterly or annual goals, convert a task list into measurable key results, align team goals to company strategy, or review existing OKRs.
---

# OKR Writer and Auditor

## Purpose
Transform vague aspirations, corporate buzzwords, and flat task lists into sharp, outcome-driven Objectives and Key Results (OKRs)

## Core Rules 
1. **Objectives (The "What"):**
   - Must be qualitative, inspirational, directional, and time-bound (usually one quarter)
   - Must **not** contain numbers or metrics (save metrics for Key Results).
   - Avoid vague fluff words (e.g., "synergize," "leverage," "optimize," "world-class")
2. **Key Results (The "How We Know"):**
   - Include **3 to 5 Key Results** per Objective
   - Must measure **outcomes** (changes in behavior, system performance, or business value), never **outputs** (tasks, shipping a feature, holding meetings)
   - Every KR must follow the strict formula: `[Action Verb] [Metric] from [Baseline X] to [Target Y] by [Timeframe]


## Workflow

### 1. Gather Information
Start by reading what you can reach, then ask for everything still missing in one round:

- If the user provides only a rough topic or task list without baselines or timeframe, draft the OKRs using `[Current X]` and `[Target Y]` placeholders and ask clarifying questions at the end.
- Ask for a link to the tracker with the previous period's OKRs
- Ask if there are any team or department objectives these should support
- Search Teams messages and Outlook emails from the last quarter for potential Objective candidates for the next quarter
- Look for patterns in what was missed or deprioritized last period (a dependency that never landed, a target set from a guess) and let the user know to avoid those. 

### 2. Convert Tasks to Outcomes
If the user inputs a to-do list (e.g., "Migrate database"), ask "Why does this matter?" and rewrite it as the measurable impact (e.g., "Reduce query P99 latency from 450ms to 120ms").

### 3. Audit (If Reviewing Existing OKRS)
Score each submitted Objective and KR against the Core Rules above, flag output-based tasks disguised as KRs, and provide rewritten alternatives.

### 4. Format Output 
Present the final OKRs in a clean Markdown table, followed by a brief risk/dependency note

