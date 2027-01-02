# Version History

## version 2.0.0 (2027-01-01)

- first version of the Funkin' Crew's fork
- raised minimum Haxe version to 4.3.0, and added support for Haxe nightly builds
- removed `safety` lib dependency
- changed missing files with lists of includes, folders or excludes to be an error
- changed instrumentation without includes to skip the standard library and instrument itself, which caused a stack overflow
- changed arguments of macro calls to not be instrumented, because macros can depend on the exact code they get
- changed report files to be created in the current folder if the folder a program was built in does not exist
- added reports after an early `return` from `main`, uncaught exceptions, and timers and events running after `main`. browsers still need a manual call
- added reports when code without instrumentation calls `Sys.exit` on HashLink and the interpreter
- added branch coverage for `??=`, `case` guards, and arguments of `inline` calls
- added warnings for includes and folders that don't match any compiled class, and support for folders with `./` or `\`
- improved speed of profiled calls, of coverage reports for long functions, and of compiling nested arrow functions when profiling
- fixed compile errors when profiling `return` expressions that rely on the return type, call a `Void` function or contain another `return`, and arrow functions used as `Void` callbacks, see [#24](https://github.com/AlexHaxe/haxe-instrument/issues/24)
- fixed compile errors when measuring coverage of map comprehensions, some uses of `??`, comparison operators that don't return a `Bool`, and deeply nested arrow functions
- fixed compile errors in functions that end with an endless loop, inline variables that use instrumented code, null safe abstracts, and code using the name `instrument`
- fixed instrumentation changing what code does: `null` elements in array comprehensions, overloaded operators called for comparisons with `null`, mixed up variables of nested blocks, and method calls on `Dynamic` objects losing their object on JS and Neko
- fixed Neko rejecting functions with long or nested conditions when measuring coverage
- fixed wrong line numbers in multi-line `return` and `throw` expressions
- fixed crashes and lost data in programs with multiple threads
- fixed `main` functions of other types creating reports while the program is still running
- fixed coverage ignoring code in ternary branches, on the right side of `??` and in string interpolation, and counting `macro` functions and types that only have `macro` functions as not covered
- fixed code in the argument of `Sys.exit` missing in reports, and repeated reports when a program exits
- fixed missing coverage data for files cached by a compilation server, and for files with absolute Windows paths
- fixed coverage reporters counting lines as covered when only the code around them was executed, e.g. the closing brace of a loop
- fixed profiler call tree after exceptions, after a `switch` without a matching case, and for arrow functions, including callbacks of generic functions
- fixed profiler times of threads, recursive functions and running calls, and mixed up functions on the same line
- fixed profiler memory use growing with every call, times of single calls are only stored when using `-D profiler-cpuprofile-reporter`
- fixed profiling not including types that are only used through reflection
- fixed missing branches and duplicate function names in LCOV reports, structure of JaCoCo reports, and escaping of paths in Codecov reports
- fixed JaCoCo reports not matching the official DTD
- fixed `lcov --branch-coverage` rejecting LCOV reports. executed lines without any taken branch, e.g. loops without elements, now have an additional branch
- fixed Codecov reports showing some executed lines with branches as missed
- fixed branch percentages above 100% for methods in EMMA reports
- fixed subtotal of files without a folder and missing subtotals of unrelated folders in `ConsoleCoverageFileSummaryReporter`
- fixed line totals counting lines with more than one function multiple times, and JaCoCo line totals not matching the lines of a file
- fixed times, line numbers, script ids and debug output of `.cpuprofile` files, and times in D3 flame graphs of long sessions
- fixed invalid percentages without data or in large projects
- fixed absolute paths for report files, and `ConsoleCoverageFileSummaryReporter` failing for files with relative paths or without a folder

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
