First, check the incident is not a duplicate of another ticket. If it
is, find out whether that ticket, the primary, already has a work
item: run the tracker's claim on it with dryRun=true, which writes
nothing. Record duplicate-of with the primary's stable id, its
display id and why, and wait for a person to approve
duplicate-confirmation. Once it is approved, move the work to the
primary. When the primary has no work item, retarget this work item
onto the primary's externalRefs and publish at once, then write the
primary's timeline here. When it has one, take the duplicate exit.

Build the timeline with the person from what they have: chat logs,
alerts, dashboards, their memory. Record timeline with the incident's
name, a one-line summary, the events in order (when, and what
happened) and the impact on the people the service is for. Record
only what the sources say; mark anything that is a guess as one.
