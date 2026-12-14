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
- **Database:** instructors sign in with email and password. Every change saves to Supabase automatically about a second after you stop typing, and **Save** saves straight away. Each instructor sees only their own classes.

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

## Database setup (Supabase)

The page connects to the project's Supabase URL and publishable key, set at the top of the script (`SB_URL`, `SB_KEY`). The publishable key is meant to be public: row-level security is what keeps each instructor's data private.

To use your own Supabase project instead:

1. Run `supabase/schema.sql` in the Supabase SQL editor.
2. Replace `SB_URL` and `SB_KEY` in `index.html` with your project's URL and publishable key.
3. In **Authentication → URL Configuration**, set **Site URL** to where the page is hosted (for example `https://<user>.github.io/student_grade/`), so confirmation and password-reset emails link back to it.

Tables: `courses`, `tasks`, `students`, `scores`. The `save_course(p jsonb)` function saves a whole course in one transaction.

## Privacy

The repository ships with no student data. Student names, SR codes and grades are stored in Supabase behind each instructor's login, so don't commit exported CSVs or a copy of `index.html` with real student data to a public repository.
