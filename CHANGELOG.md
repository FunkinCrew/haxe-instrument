# Version History

## Funkin' fork

- raised minimum Haxe version to 4.3.0
- removed `safety` lib dependency
- changed missing files with lists of includes, folders or excludes to be an error
- changed report files to be created in the current folder if the folder a program was built in does not exist
- added reports after an early `return` from `main`, uncaught exceptions, and timers and events running after `main`. browsers still need a manual call
- added reports when code without instrumentation calls `Sys.exit` on HashLink and the interpreter
- added warnings for includes and folders that don't match any compiled class, and support for folders with `./` or `\`
- changed instrumentation without includes to skip the standard library and instrument itself, which caused a stack overflow
- changed arguments of macro calls to not be instrumented, because macros can depend on the exact code they get
- improved speed of profiled calls and of coverage reports for long functions
- fixed profiling breaking compilation of `return` expressions that rely on the return type or call a `Void` function, and of arrow functions used as `Void` callbacks, see [#24](https://github.com/AlexHaxe/haxe-instrument/issues/24)
- fixed coverage breaking compilation of map comprehensions, some uses of `??`, and comparison operators that don't return a `Bool`
- fixed method calls on `Dynamic` objects losing their object on JS and Neko, if an argument contains a condition or comparison
- fixed variables of nested blocks replacing variables with the same name outside of them
- fixed compile errors for inline variables that use instrumented inline functions, constructors or operators
- fixed compilation with Haxe nightly builds
- fixed compile time of nested arrow functions doubling with every level when profiling
- fixed missing times of running functions in profiler summary and CSV report, e.g. after `Sys.exit`
- fixed wrong line numbers in multi-line `return` and `throw` expressions, and a stack overflow when compiling deeply nested arrow functions
- fixed Neko rejecting functions with long or nested conditions when measuring coverage
- fixed profiling not including types that are only used through reflection
- fixed `main` functions of other types creating reports while the program is still running
- fixed crashes and lost data in Python programs with multiple threads
- fixed debug output, times, line numbers and script ids of `.cpuprofile` files
- fixed compile errors in functions that end with an endless loop, and when profiling `return return`
- fixed compile errors in code using the name `instrument`, and null safety errors in abstracts
- fixed coverage adding `null` elements to array comprehensions, and calling overloaded operators for comparisons with `null`
- fixed coverage ignoring code in ternary branches and on the right side of `??`, and counting `macro` functions as not covered
- fixed missing coverage data for files cached by a compilation server, and for files with absolute Windows paths
- fixed crashes and lost coverage data in programs with multiple threads
- fixed call tree of profiler after exceptions, after a `switch` without a matching case, and for arrow functions
- fixed profiler counting times of threads, recursive functions and running calls repeatedly, and mixing up functions on the same line
- fixed profiler memory use growing with every call, times of single calls are only stored when using `-D profiler-cpuprofile-reporter`
- fixed all coverage reporters counting lines as covered when only the code around them was executed
- fixed missing branches and duplicate function names in LCOV reports, structure of JaCoCo reports, and escaping of paths in Codecov reports
- fixed invalid percentages without data or in large projects, and invalid times in D3 flame graphs of long sessions
- fixed `ConsoleCoverageFileSummaryReporter` failing for files with relative paths or without a folder
- fixed absolute paths for report files

## version 1.4.0 (2025-01-22)

- adjusted line coverage calculation
- added branch coverage on for expressions
- fixed LCOV reporter to show partial coverage for branches
- fixed coverage collection on empty switch cases

## version 1.3.1 (2025-01-07)

- fixed null reference when resetting attributable coverage for a zero coverage file

## version 1.3.0 (2025-01-07)

- added support for attributable coverage

## version 1.2.0 (2024-06-02)

- added `-D instrument-quiet` conditional to skip printing dots during instrumentation
- added support for null coalesence operator (??), fixes [#17](https://github.com/AlexHaxe/haxe-instrument/issues/17)
- added support for null safe operator (?.), fixes [#17](https://github.com/AlexHaxe/haxe-instrument/issues/17)
- added try…catch branch coverage
- added debugPosition to debug output
- added sub-total lines to ConsoleCoverageFileSummaryReporter to display summary per folder group
- added support for file based configuration of profiler and coverage folders and packages
- fixed exception in calcStatistic with empty coverage data
- fixed handling of abstract constructors
- fixed branch coverage with abstract op overload, fixes [#11](https://github.com/AlexHaxe/haxe-instrument/issues/11)
- fixed macro positions from showing coverage in wrong places
- fixed branch coverage affecting expressions contained within
- fixed inline handling for return and throw
- fixed @:implicitReturn handling
- fixed handling of empty blocks
- fixed ifs without else branch
- fixed missing profiler exitFunction calls, fixes [#21](https://github.com/AlexHaxe/haxe-instrument/issues/21)
- refactored call hierarchy data collection
- reduced number of blocks in blocks when instrumenting

## version 1.1.0 (2020-07-30)

- added support for field level exclusion metadata
- added safety lib dependency
- fixed handling of abstract types, fixes [#1](https://github.com/AlexHaxe/haxe-instrument/issues/1)
- fixed keeping inlining for abstract fields, fixes [#2](https://github.com/AlexHaxe/haxe-instrument/issues/2)
- fixed instrumentation of null safety enabled code, fixes [#4](https://github.com/AlexHaxe/haxe-instrument/issues/4)
- refactored code to be more null safe

## version 1.0.0 (2020-07-24)

- initial version
