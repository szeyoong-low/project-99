# Project 99

A grassroots initiative to help Imperial Computing achieve enterprise-grade site reliability.

**See the live dashboard at <https://doc-status.online>.** It shows whether GitLab, LabTS and Scientia are up, and needs no login. You can also query the raw data in [Prometheus](https://doc-status.online/prometheus/).

## Problem statement

[Imperial College London's Department of Computing](https://www.imperial.ac.uk/computing/) hosts all of their teaching and research services on-prem. Their infrastructure is struggling to keep up with users' needs.

- Version control and assignment submission services frequently go down near deadlines and during other periods of high usage.

- Students swamp course Q&A boards with complaints about downtime and requests for extensions.

- Service degradation frequently happen without warning, regardless of whether they are due to unforeseen technical failures or planned downtime.

- The [Computing Support Group (CSG)](https://www.imperial.ac.uk/computing/people/csg/) running the underlying infrastructure is severely understaffed and under-resourced. They do not have sufficient manpower to administer the department's systems and complete crucial upgrades, let alone provide support outside of working hours when most incidents happen (especially around 7pm deadlines).

- Students have become apathetic about the reliability of deparment services. Sentiment towards CSG and developers is negative.

## Diagnosis

As a student and a volunteer, I believe I can make the greatest impact by focusing on problems that can be solved from the application layer without needing privileged access to the system or changes that require external approvals and actions. Besides building new tools, I also want to drive the process changes necessary to make my technical solutions successful.

The following are a subset of the problems I observed, on which I have acheived some alignment with stakeholders.

- Lack of binding SLOs regarding the system's uptime.

- Lack of systematic incident management.

- Reliance on users reporting failures.

- Lack of an effective medium of communication between CSG and their stakeholders.

## Proposed solutions

### Phase 1: Monitoring and observability

Read about the design and implementation details [here](https://github.com/szeyoong-low/project-99/wiki).

- Publish site reliability metrics such as the uptime of key services.

- Establish a monitoring and observability system to support automated incident detection.

### Phase 2: Incident response

- Build a one-stop shop for incident management, centred around an ticket board where students and staff can report incidents, vote for serious ones to be escalated, and get progress updates on fixes.

- Allow CSG to announce planned downtime.

### Phase 3: Stakeholder management

- Schedule regular engagement sessions to discuss site reliability issues, similar to the student-staff committee meeting cadence.

## Outcomes defining success

- Establish site reliability as an equal priority to safety and security.

- Articulate the challenges faced by CSG, so as to catalyse conversations amongst decision makers about expediting the necessary upgrades to key systems and providing CSG with the right resources.

- Help CSG manage stakeholders like central ICT and users more effectively, while providing stakeholders with more transparency and accountability.

- Move CSG's posture from incident response towards preventive maintenance, while reducing their workload by streamlining incident management.

- Effectively identify the main points of failure by contextualising observations from server logs.

## Stakeholder management

To validate my ideas and seek feedback as I iterate, I have been working closely with CSG staff. I plan to meet with the [electronic marking systems](https://www.imperial.ac.uk/staff/educational-development/teaching-toolkit/remote-online-learning/case-studies/electronic-marking-and-tests/) and [EdTech](https://edtech.pages.doc.ic.ac.uk/) teams to get their buy-in.

## Project roadmap

My objective is to build a minimum viable product of phase 1 that I can hand over to CSG once it is has proven its value or if I need privileged system access.

Phase 2 will most likely be done as part of the [Designing for Real People](https://www.imperial.ac.uk/computing/current-students/course-admin/noticeboards/second-year/projects/) group project in the summer term.

Phase 3 will require broader awareness of the importance of Project 99, which is best provided by a strong demonstration of value from phases 1 and 2.

## Behind the name

[99% availability](https://sre.google/sre-book/availability-table/) is considered by the site reliability community as [below the baseline expectations](https://monitoristic.com/blog/uptime-sla-explained) for any system depended upon by real-world users. Nonetheless, my objective is to get Imperial Computing from having no SLO to fighting for an acceptable one. Rigour is the first step in the transition from a "system administration" approach to a "site reliability engineering" approach.
