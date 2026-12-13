# BatStateU Grading Portal

A single-page grading portal for a college course, built from the BatStateU grading sheet (SylContents / List / GradingSheet). Open `index.html` in a browser: no build step and no server needed.

## Features

- **Course subjects:** add as many subjects as you handle. Each one keeps its own students, scores, weights and grading scale. When you add a subject, you can copy the setup and the student list from the current one.
- **Edit a course subject:** click **Edit course subject** under the subject cards to change the code, title, section, academic year, semester or instructor, or to delete the subject.
- **Add students:** enter an SR code (formatted as `23-41234`) and a name, or paste many rows straight from Excel (SR code, then a tab or comma, then the name). Duplicate SR codes are rejected.
- **Gradebook:** key in raw scores for each assessment task. The final grade (FG), GPE and remarks are computed as you type. INC and DRP can be set per student. Press Enter to move down a column.
- **Class performance:** shows the share of students meeting the assessment target on each task (compared with the class performance target) and the GPE distribution.
- **Weights & grading tab:**
  - Course details (code, title, section, academic year, semester, instructor)
  - Assessment tasks, weights (must total 100%) and total raw marks
  - Editable grading scale (FG cut-offs → GPE → remarks), with a reset to the default BatStateU scale
  - Transmutation settings (passing raw % and base grade), with a live preview
  - Assessment target and class performance target
- **Export:** download a CSV, or copy as tab-separated text to paste into Excel.
- **Saving:** stored in your browser's localStorage when you press **Save**.

## Grading formula

For each task, `p = raw / max × 100`:

- if `p > 60`: `grade = 5/8 × p + 37.5`
- otherwise: `grade = 5/12 × p + 50`

Each task's grade is multiplied by its weight ÷ 100, and the results are summed to get the FG. The FG is rounded and looked up in the scale:

| FG | GPE | Remarks |
|---|---|---|
| 98–100 | 1.00 | Passed |
| 94–97 | 1.25 | Passed |
| 90–93 | 1.50 | Passed |
| 88–89 | 1.75 | Passed |
| 85–87 | 2.00 | Passed |
| 83–84 | 2.25 | Passed |
| 80–82 | 2.50 | Passed |
| 78–79 | 2.75 | Passed |
| 75–77 | 3.00 | Passed |
| 70–74 | 4.00 | Conditional |
| 0–69 | 5.00 | Failed |

A blank score counts as 0, matching the spreadsheet. The 60% breakpoint and the base grade of 50 can be changed in the Weights & grading tab.

## Privacy

The repository ships with an empty class list. Student names, SR codes and grades you enter stay in your own browser, so don't commit exported CSVs or a copy of `index.html` with real student data to a public repository.
