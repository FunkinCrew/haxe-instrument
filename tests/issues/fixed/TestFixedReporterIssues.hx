package issues.fixed;

import haxe.Timer;
import instrument.coverage.ExpressionInfo;
import instrument.coverage.FieldInfo;
import issues.ReporterTestCase;
import utest.Assert;

class TestFixedReporterIssues extends ReporterTestCase
{
  static inline final SHORT_FUNCTION_LINES:Int = 400;
  static inline final LENGTH_FACTOR:Int = 6;

  /**
   * the same number of lines should take about as long in one function as in several shorter ones
   */
  public function testReportTimeOfLongFunctions()
  {
    var shortSeconds:Float = Timer.stamp();
    for (_ in 0...LENGTH_FACTOR)
    {
      makeFunction(SHORT_FUNCTION_LINES).calcStatistic(id -> 1);
    }
    shortSeconds = Timer.stamp() - shortSeconds;

    var longSeconds:Float = Timer.stamp();
    makeFunction(SHORT_FUNCTION_LINES * LENGTH_FACTOR).calcStatistic(id -> 1);
    longSeconds = Timer.stamp() - longSeconds;

    Assert.isTrue(longSeconds < shortSeconds * 3 + 0.05, 'takes $longSeconds s instead of $shortSeconds s');
  }

  function makeFunction(lines:Int):FieldInfo
  {
    var field:FieldInfo = new FieldInfo(0, "long", "Main.hx:1", 1, lines);
    for (line in 1...lines + 1)
    {
      field.expressions.push(new ExpressionInfo(line, 'Main.hx:$line', line, line));
    }
    return field;
  }
}
