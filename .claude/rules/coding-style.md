# Coding style

- Early returns: check one expectation at a time and return as soon as it fails (invalid format? return. Not in the database? return.), so the happy path ends the function unindented. Prefer to avoid nested ifs or combined conditions that mix several checks.
