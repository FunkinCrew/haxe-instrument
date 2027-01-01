package issues.fixed;

import issues.CompileTestCase;

class TestFixedCompileIssues extends CompileTestCase
{
  public function testVariablesNamedInstrument()
  {
    assertSameBehavior("VariableNames", ["coverage", "profiling"]);
  }
}
