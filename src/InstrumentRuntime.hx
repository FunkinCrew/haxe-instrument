/*
 * names used by instrumented code to call the library.
 *
 * `instrument.coverage.CoverageContext` would not compile in a scope that has a variable or field named `instrument`
 */
typedef InstrumentCoverage = instrument.coverage.CoverageContext;
typedef InstrumentProfiler = instrument.profiler.Profiler;
typedef InstrumentControl = instrument.Instrumentation;
