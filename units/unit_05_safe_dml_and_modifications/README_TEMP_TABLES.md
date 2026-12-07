# Temporary Tables - Complete Learning Package

## 📍 Location
`units/unit_05_safe_dml_and_modifications/`

## 🎯 What You'll Learn

**Temporary tables enable safe, readable, multi-step data analysis without touching production tables.**

After this module, you'll understand:
- ✅ When & why to use temp tables
- ✅ How to build data pipelines in stages
- ✅ Data validation patterns for external data
- ✅ Multi-dimensional analytical aggregations
- ✅ Real-world ETL workflows

---

## 📚 6 Files (70 KB Total)

### ⭐ **START HERE** - Lecture Files (for in-class teaching)

#### 1. `temp_tables_lecture.sql` (5.5 KB) 
The condensed version perfect for a 20-minute class.

**What's Inside:**
- Example 1: Simple staging (filtering + analysis)
- Example 2: Data validation (cleaning messy vendor data)
- Example 3: Multi-stage analysis (building retention risk scoring)

**How to Use:**
```bash
# Just run this during your lecture
psql -U postgres -d cmap1815 -f temp_tables_lecture.sql
```

**Time Required:** 10-15 minutes to run and discuss

---

#### 2. `LECTURE_COMPANION.md` (8.8 KB)
Instructor guide with talking points, demo script, and discussion questions.

**What's Inside:**
- Detailed explanations for each example
- Timing notes for live demo
- Thought questions for students
- Follow-up assignment ideas
- Common student Q&A

**How to Use:**
```bash
# Read before teaching
less LECTURE_COMPANION.md

# Reference during class for talking points
```

---

### 📚 **FULL TRAINING** - Comprehensive Files

#### 3. `temp_tables_exercise.sql` (19 KB)
Complete 3-scenario exercise with test data and verification queries.

**What's Inside:**
- **Scenario 1:** Compensation analysis (4 temp tables, outlier detection, risk scoring)
- **Scenario 2:** Data validation (raw feed → validation → production)
- **Scenario 3:** Sales warehouse (5 dimensional tables, multi-stage aggregation)

**How to Use:**
```bash
# Run the entire exercise
psql -U postgres -d cmap1815 -f temp_tables_exercise.sql

# Or in psql interactive mode:
# \i temp_tables_exercise.sql
```

**Time Required:** 20-30 minutes to run

---

#### 4. `TEMP_TABLES_GUIDE.md` (9.5 KB)
Detailed guide with learning objectives, business context, and 12 practice questions.

**What's Inside:**
- Overview of all 3 scenarios
- Why temp tables are useful (benefits table)
- Best practices and patterns
- 12 practice questions (with answers in TEMP_TABLES_SOLUTIONS.sql)
- Extension challenges for advanced students

**How to Use:**
```bash
# Read for deeper understanding
less TEMP_TABLES_GUIDE.md

# Reference when doing practice questions
```

---

### 📖 **REFERENCE** - Quick Lookup Files

#### 5. `TEMP_TABLES_QUICK_REFERENCE.md` (13 KB)
Cheat sheet with all syntax, patterns, and functions.

**What's Inside:**
- CREATE TEMP TABLE syntax examples
- All code snippets from the exercise (organized by scenario)
- Function reference table (TRIM, CAST, regex, etc.)
- Regex pattern examples
- Common SQL patterns
- Common mistakes to avoid

**How to Use:**
```bash
# Print this out for students
cat TEMP_TABLES_QUICK_REFERENCE.md | less

# Use as reference while coding
```

**Best For:** Student handout, quick lookup while practicing

---

#### 6. `TEMP_TABLES_SOLUTIONS.sql` (15 KB)
Complete answer key for all practice questions.

**What's Inside:**
- Answers to all 12 practice questions
- Extension challenge solutions
- Grading rubric for instructors
- Analysis of results and interpretations
- Common student mistakes to watch for

**How to Use:**
```bash
# As instructor: verify your answers match
psql -U postgres -d cmap1815 -f TEMP_TABLES_SOLUTIONS.sql

# As student: check your work after attempting questions
less TEMP_TABLES_SOLUTIONS.sql
```

---

## 🚀 Quick Start Paths

### Path A: Quick Lecture (20 min)
```
1. Review LECTURE_COMPANION.md (5 min)
2. Run temp_tables_lecture.sql (10 min)
3. Discuss key points (5 min)
```
Perfect for: Class time when you want concept coverage without deep practice

### Path B: Interactive Workshop (90 min)
```
1. Instructor: temp_tables_lecture.sql demo (15 min)
2. Students: Read TEMP_TABLES_GUIDE.md (15 min)
3. Students: Run temp_tables_exercise.sql (15 min)
4. Students: Answer questions in TEMP_TABLES_GUIDE.md (30 min)
5. Review: Check TEMP_TABLES_SOLUTIONS.sql (15 min)
```
Perfect for: Lab sessions or extended classes

### Path C: Self-Study (2+ hours)
```
1. TEMP_TABLES_QUICK_REFERENCE.md (10 min) - syntax review
2. temp_tables_lecture.sql (15 min) - see examples
3. TEMP_TABLES_GUIDE.md (20 min) - understand concepts
4. temp_tables_exercise.sql (30 min) - hands-on practice
5. Practice questions (30 min) - test understanding
6. Extensions (30-45 min) - deepen skills
7. TEMP_TABLES_SOLUTIONS.sql (15 min) - verify answers
```
Perfect for: Homework, self-directed learning, or reference material

---

## 📋 What's in Each Scenario

### Scenario 1: Compensation Analysis
**Business Problem:** HR wants to identify salary inequality and retention risks.

**What You'll Build:**
1. `temp_active_employees` - Filter active employees
2. `temp_dept_salary_stats` - Department salary statistics
3. `temp_salary_outliers` - Identify high/low earners
4. `temp_retention_scoring` - Score flight risk employees

**Key Skills:** Aggregation, statistics, outlier detection, CASE scoring

**Practice Questions:**
- Which department has highest salary variance?
- Identify 2-3 retention risk employees
- What's the median salary per department?

---

### Scenario 2: Data Validation & ETL
**Business Problem:** Vendor sends dirty product data that can't be trusted.

**What You'll Build:**
1. `temp_vendor_raw_feed` - Load unvalidated data
2. `temp_vendor_cleaned` - Validate and clean

**Key Skills:** Regex validation, string cleaning, CASE flagging, error reporting

**Practice Questions:**
- How many records failed validation?
- What are the most common issues?
- What percentage is production-ready?
- Describe the safe ETL workflow

---

### Scenario 3: Sales Warehouse
**Business Problem:** Build comprehensive sales analytics dashboard.

**What You'll Build:**
1. `temp_sales_transactions` - Denormalized fact table
2. `temp_employee_sales_performance` - Employee KPIs
3. `temp_product_performance` - Product metrics
4. `temp_location_performance` - Regional performance
5. `temp_executive_dashboard` - Executive summary

**Key Skills:** Complex JOINs, multi-level aggregation, denormalization, KPIs

**Practice Questions:**
- Who is the top performer?
- Which product/category drives most revenue?
- Which location is strongest?
- What's average order value?

---

## 🔄 How Files Connect

```
Learning Journey:

LECTURE_COMPANION.md (teaches)
       ↓
temp_tables_lecture.sql (demonstrates)
       ↓
TEMP_TABLES_GUIDE.md (explains in depth)
       ↓
temp_tables_exercise.sql (comprehensive practice)
       ↓
TEMP_TABLES_QUICK_REFERENCE.md (lookup as needed)
       ↓
TEMP_TABLES_SOLUTIONS.sql (verify & learn)
```

---

## ⏱️ Time Breakdown

| Activity | Time | File | Difficulty |
|----------|------|------|------------|
| Quick lecture | 20 min | temp_tables_lecture.sql | ⭐ |
| Read guide | 15 min | TEMP_TABLES_GUIDE.md | ⭐ |
| Run exercise | 20 min | temp_tables_exercise.sql | ⭐⭐ |
| Answer questions | 30 min | TEMP_TABLES_GUIDE.md | ⭐⭐ |
| Reference lookup | as needed | TEMP_TABLES_QUICK_REFERENCE.md | ⭐ |
| Extensions | 45 min | TEMP_TABLES_GUIDE.md | ⭐⭐⭐ |
| **Minimum total** | **45 min** | Quick + lecture | |
| **Full workshop** | **2.5 hrs** | All except extensions | |

---

## 💡 Key Concepts

### What ARE Temp Tables?
Tables that exist only during your database session. Automatically deleted when you disconnect.

### Why USE Them?
1. **Safety** - Don't touch production data
2. **Clarity** - Better than nested subqueries
3. **Reusability** - Reference in multiple queries
4. **Debugging** - Test each stage independently

### When to USE Them?
✅ Multi-step data analysis
✅ Validating external data
✅ Building data pipelines
✅ Complex aggregations

### When NOT to USE Them?
❌ Simple one-off queries (use WHERE clause)
❌ Data needs to persist (use regular TABLE)
❌ Single query with subqueries (use CTE)

---

## 🎯 Learning Outcomes

After completing this module, you can:

**Understand & Explain:**
- [ ] What temporary tables are and why they exist
- [ ] Advantages over nested subqueries
- [ ] When to use vs. alternatives (CTEs, views)
- [ ] Safety benefits for data engineering

**Create & Use:**
- [ ] CREATE TEMP TABLE syntax
- [ ] Filter, aggregate, and denormalize data
- [ ] Build multi-stage data pipelines
- [ ] Validate external data before production

**Apply SQL Techniques:**
- [ ] Regex pattern matching for validation
- [ ] String cleaning (TRIM, CAST, REPLACE)
- [ ] Complex aggregations with multiple dimensions
- [ ] Multi-table denormalization
- [ ] CASE statements for scoring/flagging
- [ ] Window functions for analytics

**Think Like a Data Engineer:**
- [ ] Design staging pipelines
- [ ] Plan data quality checks
- [ ] Flag problematic records
- [ ] Structure analysis for debugging
- [ ] Document data transformations

---

## 🎓 Grading

If using as coursework:

**Basic (80%):** Correctly answer 10 of 12 questions
**Proficient (90%):** Correctly answer all 12 questions
**Advanced (100%):** Answer all questions + complete 2 extensions

See TEMP_TABLES_SOLUTIONS.sql for grading rubric.

---

## 📝 Instructor Notes

### Customization Ideas
- Replace sample data with your company's actual scenarios
- Modify validation rules to match your data quality issues
- Adapt KPIs in Scenario 3 to your business metrics
- Create additional scenarios from your data challenges

### Common Student Issues
- Forgetting temp tables are session-specific
- Over-complicating when simple queries suffice
- Not verifying at each stage
- Misunderstanding regex patterns

### Best Practices for Teaching
1. Run lecture example live in class (not recorded)
2. Pause between examples to discuss
3. Have students predict output before running
4. Emphasize "safety first" philosophy
5. Show production systems where this is used

---

## 📖 Prerequisites

**You Should Know:**
- SELECT, WHERE, JOIN basics
- GROUP BY and aggregation functions
- Basic string functions (UPPER, LOWER)

**You Will Learn:**
- Regex pattern matching
- Advanced aggregation patterns
- Data pipeline design
- ETL best practices

---

## 🔗 Related Topics

**Before this lesson:** UPDATE, DELETE, transactions
**After this lesson:** Views, materialized views, window functions
**In practice:** CTEs, subqueries, query optimization

---

## ✉️ Questions & Support

**If something doesn't work:**
1. Check PostgreSQL version (need 14+)
2. Verify database has required tables (employees, products, orders)
3. Run setup script: `psql -U postgres -d cmap1815 -f setup_chap1.sql`
4. Check that your user has CREATE TEMP TABLE permissions

**If a query fails:**
1. Run queries one at a time (not all at once)
2. Check that previous temp table exists
3. Read error message carefully (it usually tells you what's wrong)
4. Look up specific function in TEMP_TABLES_QUICK_REFERENCE.md

---

## 📊 Statistics

- **Total Material:** 70 KB, 6 files
- **Code Examples:** 600+ lines of SQL
- **Documentation:** 3,500+ lines
- **Practice Questions:** 12 total (with solutions)
- **Extension Challenges:** 4 advanced topics
- **Estimated Learning Time:** 45 minutes to 2.5 hours

---

## 🏁 Next Steps

1. **First time?** Start with `LECTURE_COMPANION.md` or `temp_tables_lecture.sql`
2. **Want deep dive?** Follow Path C (Self-Study) above
3. **Teaching a class?** Use Path A or B
4. **Need quick reference?** Use `TEMP_TABLES_QUICK_REFERENCE.md`

---

**Happy learning! 🚀**

*P.S. These files were designed to be modular - use just what you need, or complete the full path.*
