# Version History

## Funkin' fork

- raised minimum Haxe version to 4.3.0
- removed `safety` lib dependency
- fixed coverage adding `null` elements to array comprehensions with an `if` without `else`, and breaking compilation of map comprehensions
- fixed LCOV and Codecov reporters showing lines as covered when only the code around them was executed
- changed LCOV line totals to match the reported lines
- fixed missing reports when `main` returns early
- fixed missing coverage data for files cached by a compilation server
- fixed missing instrumentation of code inside ternary branches and on the right side of `??` when using coverage
- fixed profiling breaking compilation of `return` expressions that rely on the function's return type or call a `Void` function, see [#24](https://github.com/AlexHaxe/haxe-instrument/issues/24)
- fixed profiling breaking compilation of arrow functions used as `Void` callbacks inside constructors
- fixed coverage breaking compilation of `??` when the right side needs a type conversion, or the left side can't be `null` on static targets
- fixed null safety errors in instrumented abstracts using `@:nullSafety`
- fixed profiler never releasing finished calls
- changed profiler to only store the times of every single call when using `-D profiler-cpuprofile-reporter`
- fixed profiler listing calls below functions that already ended with an exception, or with a `switch` that has no matching case
- fixed profiler recording the exit of arrow functions before running them
- fixed exception in profiler when a function exits that was not recorded on entry
- fixed crashes and lost coverage data when other threads are running during a report or start with the first instrumented call
- fixed coverage of files with absolute Windows paths getting assigned to made-up `SomeMacro` types
- fixed endless loop in `ConsoleCoverageFileSummaryReporter` for files with paths starting with `./` or `../`
- fixed exception in `ConsoleCoverageFileSummaryReporter` for files without a folder
- fixed instrumentation breaking compilation of code with a variable or field named `instrument`
- fixed coverage breaking compilation of overloaded comparison operators that don't return a `Bool`
- fixed profiler counting the time of threads twice, and adding time of running calls again with every report
- fixed profiler mixing up functions that start on the same line
- fixed profiler summaries adding up the time of nested calls in recursive functions
- improved speed of profiled calls, especially in programs that start many threads
- fixed `macro` functions counting as not covered
- fixed slow coverage reports for long functions
- fixed line totals of console, EMMA and JaCoCo reporters counting lines as covered when only the code around them was executed
- fixed invalid percentages in coverage reports without data or with more than 200000 items
- fixed invalid times in D3 flame graphs of long sessions
- fixed invalid JSON in Codecov reports for paths with backslashes
- fixed LCOV reports listing only one branch per line, and using the same name for functions of different types
- fixed structure of JaCoCo reports, and lines counting as covered when only the code around them was executed
- fixed absolute paths for report files
- changed missing files with lists of includes, folders or excludes to be an error
- changed report files to be created in the current folder when a program runs on a different machine than it was built on
- fixed profiling breaking compilation of functions without a return type hint that return an untyped `cast` and the result of a `Void` function
- fixed missing reports when `main` ends with an uncaught exception
- fixed missing reports on HashLink and the interpreter when code without instrumentation calls `Sys.exit`
- fixed reports missing everything that runs in timers and events after the end of `main`, on HTML5 you still have to end coverage or profiling yourself
- fixed comparisons with `null` calling overloaded `==` and `!=` operators of abstracts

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
