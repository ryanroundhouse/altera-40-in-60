# Altea 40 In 60

This context describes a personal fitness challenge tracker for recording completed class attendance and measuring progress against the challenge mix.

## Language

**Class Attendance**:
One completed fitness class recorded in the tracker.
_Avoid_: class, workout, session

**Qualifying Attendance Count**:
The number of **Class Attendances** that count toward the 40-attendance finish target after each **Class Category** is capped at its **Category Target**.
_Avoid_: raw total, uncapped total

**Class Category**:
The single challenge category assigned to a **Class Attendance**.
_Avoid_: type, kind

**Strength**:
A **Class Category** for strength-focused attendance.

**Mobility**:
A **Class Category** for mobility-focused attendance.

**Conditioning**:
A **Class Category** for conditioning-focused attendance.

**Challenge Period**:
The 60 calendar days from June 29, 2026 through August 27, 2026, inclusive.
_Avoid_: challenge window, program dates

**Challenge Pace**:
The expected progress rate of 40 **Class Attendances** across the **Challenge Period**.
_Avoid_: weekly average, five per week

**Category Target**:
The full-challenge attendance goal for one **Class Category**.
_Avoid_: weekly quota, category split

**Category Pace**:
The expected progress rate for a **Class Category** toward its **Category Target** across the **Challenge Period**.
_Avoid_: weekly category quota, category average

**Pace Status**:
The ahead, on track, or behind state for actual attendance compared with expected pace.
_Avoid_: progress status, schedule status

**Challenge Completion**:
The state where the total attendance target and all **Category Targets** have been met.
_Avoid_: done, finished

**Attendance Date**:
The calendar date when a **Class Attendance** occurred.
_Avoid_: log date, entry date

**Attendance Correction**:
A change to or removal of an existing **Class Attendance**.
_Avoid_: undo, adjustment

## Relationships

- A **Class Attendance** has exactly one **Class Category**
- A **Class Attendance** has exactly one **Attendance Date**
- Multiple **Class Attendances** may share the same **Attendance Date** and **Class Category**
- A **Class Category** is one of **Strength**, **Mobility**, or **Conditioning**
- Every **Attendance Date** must fall within the **Challenge Period**
- An **Attendance Correction** may change a **Class Attendance** or remove it from the challenge
- New **Class Attendances** cannot be created before the **Challenge Period** begins
- New **Class Attendances** may be created after the **Challenge Period** ends when their **Attendance Date** is within the **Challenge Period**
- **Challenge Pace** is based on the 40-attendance finish target, not a five-per-week rhythm
- The **Category Targets** are 24 **Strength**, 8 **Mobility**, and 8 **Conditioning** across the **Challenge Period**
- **Qualifying Attendance Count** includes at most 24 **Strength**, 8 **Mobility**, and 8 **Conditioning** attendances
- **Category Pace** measures each **Class Category** against its own **Category Target**
- **Pace Status** is on track when actual attendance is less than one class away from expected pace
- **Challenge Completion** requires 40 **Qualifying Attendance Count** and all **Category Targets**
- Extra attendance in one **Class Category** does not compensate for a shortage in another **Class Category**
- Total **Class Attendance** may exceed 40 during the **Challenge Period**, but **Qualifying Attendance Count** cannot exceed 40

## Example dialogue

> **Dev:** "If a class blends strength and conditioning, does it create two **Class Attendances**?"
> **Domain expert:** "No, it is one **Class Attendance** with the closest single **Class Category**."

> **Dev:** "Does attendance on August 27 still count?"
> **Domain expert:** "Yes, August 27, 2026 is the final day of the **Challenge Period**."

> **Dev:** "Can a user log a class from August 28?"
> **Domain expert:** "No, **Class Attendance** outside the **Challenge Period** is not valid for this tracker."

> **Dev:** "If I add an attendance today but change the date to yesterday, which day does it count toward?"
> **Domain expert:** "It counts toward the chosen **Attendance Date**."

> **Dev:** "If two strength classes happen on July 10, is that one attendance or two?"
> **Domain expert:** "That is two **Class Attendances** with the same **Attendance Date** and **Class Category**."

> **Dev:** "If an attendance was logged with the wrong category, is that a new attendance?"
> **Domain expert:** "No, that is an **Attendance Correction** to the existing **Class Attendance**."

> **Dev:** "Should ahead or behind use five classes per week?"
> **Domain expert:** "No, **Challenge Pace** uses the 40-attendance target across the full **Challenge Period**."

> **Dev:** "Does each week need exactly three strength, one mobility, and one conditioning?"
> **Domain expert:** "No, those proportions become full-challenge **Category Targets** of 24, 8, and 8."

> **Dev:** "If total attendance is on pace but all entries are strength, is the challenge on track?"
> **Domain expert:** "Overall **Challenge Pace** is on track, but **Category Pace** for **Mobility** and **Conditioning** is behind."

> **Dev:** "If expected pace is 0.67 classes and none are logged yet, is that behind?"
> **Domain expert:** "No, **Pace Status** is still on track until the gap reaches one full class."

> **Dev:** "If there are 40 total attendances but only 6 mobility and 6 conditioning, is the challenge complete?"
> **Domain expert:** "No, **Challenge Completion** requires 40 **Qualifying Attendance Count** and every **Category Target** to be met."

> **Dev:** "Can the total go above 40 if category targets are still missing?"
> **Domain expert:** "Yes, total **Class Attendance** may exceed 40 while pursuing the remaining **Category Targets**, but the **Qualifying Attendance Count** shown toward 40 does not include category overage."

> **Dev:** "If I log a ninth mobility attendance, does the challenge total increase?"
> **Domain expert:** "No, it still appears in **Mobility**, but **Qualifying Attendance Count** only includes the first eight mobility attendances."

> **Dev:** "Can I add a forgotten July class after August 27?"
> **Domain expert:** "Yes, a new **Class Attendance** may be added after the **Challenge Period** if its **Attendance Date** is inside the period."

## Flagged ambiguities

- "class" can mean the fitness event itself or the logged completion; resolved: the tracker records **Class Attendance** only after completion.
- "five per week" and "40 in 60" imply different progress rates; resolved: **Challenge Pace** uses 40 **Class Attendances** over 60 days.
