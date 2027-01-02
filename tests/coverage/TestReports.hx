package coverage;

import haxe.DynamicAccess;
import haxe.Json;
import issues.ProgramRunner;
import issues.ProgramRunner.ProgramResult;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import utest.ITest;

/**
 * all reports of the same program. expected values are counted by hand, except for how many expressions
 * the instrumentation finds in `isPositive` and `limit`.
 *
 * `ReportMain` calls `isPositive` with 1, 2 and 0, and `limit` with 5. `ReportMain.unused` and `ReportUnused` never run.
 * a comparison used as a condition has two blocks of branches, one for the comparison and one for the condition
 */
class TestReports implements ITest
{
  static inline final MAIN_FILE:String = "tests/issues/testcases/reports/ReportMain.hx";
  static inline final TOOLS_FILE:String = "tests/issues/testcases/reports/tools/ReportTools.hx";
  static inline final REPORT_FOLDER:String = '${ProgramRunner.OUTPUT_FOLDER}/reports';

  var consoleLines:Array<String> = [];

  public function new()
  {
  }

  function setupClass()
  {
    if (FileSystem.exists(REPORT_FOLDER))
    {
      for (file in FileSystem.readDirectory(REPORT_FOLDER))
      {
        FileSystem.deleteFile('$REPORT_FOLDER/$file');
      }
    }
    var params:Array<String> = ProgramRunner.instrument("coverage", "reports");
    for (reporter in ["lcov", "codecov", "jacocoxml", "emma"])
    {
      params = params.concat(["-D", 'coverage-$reporter-reporter=$REPORT_FOLDER/$reporter']);
    }
    for (reporter in ["missing", "summary", "file-summary", "package-summary"])
    {
      params = params.concat(["-D", 'coverage-console-$reporter-reporter']);
    }
    var result:ProgramResult = ProgramRunner.run("reports.ReportMain", params);
    if (result.exitCode != 0)
    {
      throw result.output;
    }
    consoleLines = result.lines;
  }

  public function testLcov()
  {
    var files:Map<String, LcovFile> = [for (file in LcovFile.parse(File.getContent('$REPORT_FOLDER/lcov'))) file.name => file];
    Assert.same([MAIN_FILE, TOOLS_FILE], sorted([for (name in files.keys()) name]));

    var main:LcovFile = files[MAIN_FILE];
    Assert.same(["ReportMain.main" => 7, "ReportMain.unused" => 15, "ReportUnused.choose" => 23], main.functionLines);
    Assert.same(["ReportMain.main" => 1, "ReportMain.unused" => 0, "ReportUnused.choose" => 0], main.functionHits);
    Assert.same(["25: - -"], main.describeBranches());
    Assert.same([9 => 1, 10 => 1, 11 => 1, 12 => 1, 15 => 0, 16 => 0, 17 => 0, 18 => 0, 23 => 0, 24 => 0, 25 => 0, 26 => 0], main.lineHits);
    Assert.same(["FNF" => 3, "FNH" => 1, "BRF" => 2, "BRH" => 0, "LF" => 12, "LH" => 4], main.totals);

    var tools:LcovFile = files[TOOLS_FILE];
    Assert.same(["ReportTools.isPositive" => 5, "ReportTools.limit" => 10], tools.functionLines);
    Assert.same(["ReportTools.isPositive" => 3, "ReportTools.limit" => 1], tools.functionHits);
    Assert.same(["12: - 1", "12: - 1", "7: 1 2", "7: 1 2"], tools.describeBranches());
    Assert.same([7 => 3, 12 => 1], tools.lineHits);
    Assert.same(["FNF" => 2, "FNH" => 2, "BRF" => 8, "BRH" => 6, "LF" => 2, "LH" => 2], tools.totals);
  }

  public function testCodecov()
  {
    var report:{coverage:DynamicAccess<DynamicAccess<Any>>} = Json.parse(File.getContent('$REPORT_FOLDER/codecov'));
    Assert.same([MAIN_FILE, TOOLS_FILE], sorted(report.coverage.keys()));
    Assert.same([
      "10: 1", "11: 1", "12: 1", "15: 0", "16: 0", "17: 0", "18: 0", "23: 0", "24: 0", "25: 0/2", "26: 0", "9: 1"
    ], describeLines(report.coverage[MAIN_FILE]));
    Assert.same(["12: 2/4", "7: 3"], describeLines(report.coverage[TOOLS_FILE]));
  }

  function describeLines(lines:DynamicAccess<Any>):Array<String>
  {
    return sorted([for (line => hits in lines) '$line: $hits']);
  }

  /**
   * counters are `missed/covered`
   */
  public function testJaCoCo()
  {
    var report:Xml = Xml.parse(File.getContent('$REPORT_FOLDER/jacocoxml')).firstElement();
    Assert.same([
      "report coverage report: CLASS 1/2, METHOD 2/3, LINE 8/6, BRANCH 4/6, INSTRUCTION 3/12",
      "-package issues.testcases.reports: CLASS 1/1, METHOD 2/1, LINE 8/4, BRANCH 2/0, INSTRUCTION 3/4",
      "--class ReportMain: CLASS 0/1, METHOD 1/1, LINE 4/4, BRANCH 0/0, INSTRUCTION 1/4",
      "---method main: METHOD 0/1, LINE 0/4, BRANCH 0/0, INSTRUCTION 0/4",
      "---method unused: METHOD 1/0, LINE 4/0, BRANCH 0/0, INSTRUCTION 1/0",
      "--class ReportUnused: CLASS 1/0, METHOD 1/0, LINE 4/0, BRANCH 2/0, INSTRUCTION 2/0",
      "---method choose: METHOD 1/0, LINE 4/0, BRANCH 2/0, INSTRUCTION 2/0",
      '--sourcefile $MAIN_FILE: CLASS 1/1, METHOD 2/1, LINE 8/4, BRANCH 2/0, INSTRUCTION 3/4',
      "-package issues.testcases.reports.tools: CLASS 0/1, METHOD 0/2, LINE 0/2, BRANCH 2/6, INSTRUCTION 0/8",
      "--class ReportTools: CLASS 0/1, METHOD 0/2, LINE 0/2, BRANCH 2/6, INSTRUCTION 0/8",
      "---method isPositive: METHOD 0/1, LINE 0/1, BRANCH 0/4, INSTRUCTION 0/4",
      "---method limit: METHOD 0/1, LINE 0/1, BRANCH 2/2, INSTRUCTION 0/4",
      '--sourcefile $TOOLS_FILE: CLASS 0/1, METHOD 0/2, LINE 0/2, BRANCH 2/6, INSTRUCTION 0/8'
    ], describe(report, element -> [
      for (counter in element.elementsNamed("counter")) '${counter.get("type")} ${counter.get("missed")}/${counter.get("covered")}'
    ]));
  }

  /**
   * lines are `number: missed/covered instructions, missed/covered branches`
   */
  public function testJaCoCoLines()
  {
    var report:Xml = Xml.parse(File.getContent('$REPORT_FOLDER/jacocoxml')).firstElement();
    var lines:Map<String, Array<String>> = [
      for (pack in report.elementsNamed("package"))
        for (file in pack.elementsNamed("sourcefile"))
          file.get("name") => [
            for (line in file.elementsNamed("line"))
              '${line.get("nr")}: ${line.get("mi")}/${line.get("ci")}, ${line.get("mb")}/${line.get("cb")}'
          ]
    ];
    Assert.same([
      "9: 0/1, 0/0",
      "10: 0/1, 0/0",
      "11: 0/1, 0/0",
      "12: 0/1, 0/0",
      "15: 1/0, 0/0",
      "16: 1/0, 0/0",
      "17: 1/0, 0/0",
      "18: 1/0, 0/0",
      "23: 1/0, 0/0",
      "24: 1/0, 0/0",
      "25: 2/0, 2/0",
      "26: 1/0, 0/0"
    ], lines[MAIN_FILE]);
    Assert.same(["7: 0/4, 0/4", "12: 0/4, 2/2"], lines[TOOLS_FILE]);
  }

  /**
   * blocks of methods are left out, see `TestReporterIssues.testEmmaMethodBranches`
   */
  public function testEmma()
  {
    var report:Xml = Xml.parse(File.getContent('$REPORT_FOLDER/emma')).firstElement();
    Assert.same(["packages 2", "classes 3", "methods 5", "srcfiles 2", "srclines 14"], [
      for (stat in report.elementsNamed("stats").next().elements()) '${stat.nodeName} ${stat.get("value")}'
    ]);

    var all:Xml = report.elementsNamed("data").next().elementsNamed("all").next();
    Assert.same([
      "all all types: class 66.66% (2/3), method 60% (3/5), block 60% (6/10), line 42.85% (6/14)",
      "-package issues.testcases.reports: class 50% (1/2), method 33.33% (1/3), block 0% (0/2), line 33.33% (4/12)",
      '--srcfile $MAIN_FILE: class 50% (1/2), method 33.33% (1/3), block 0% (0/2), line 33.33% (4/12)',
      "---class ReportMain: class 100% (1/1), method 50% (1/2), block 0% (0/0), line 50% (4/8)",
      "----method main: method 100% (1/1), line 100% (4/4)",
      "----method unused: method 0% (0/1), line 0% (0/4)",
      "---class ReportUnused: class 0% (0/1), method 0% (0/1), block 0% (0/2), line 0% (0/4)",
      "----method choose: method 0% (0/1), line 0% (0/4)",
      "-package issues.testcases.reports.tools: class 100% (1/1), method 100% (2/2), block 75% (6/8), line 100% (2/2)",
      '--srcfile $TOOLS_FILE: class 100% (1/1), method 100% (2/2), block 75% (6/8), line 100% (2/2)',
      "---class ReportTools: class 100% (1/1), method 100% (2/2), block 75% (6/8), line 100% (2/2)",
      "----method isPositive: method 100% (1/1), line 100% (1/1)",
      "----method limit: method 100% (1/1), line 100% (1/1)"
    ], describe(all, element -> [
      for (coverage in element.elementsNamed("coverage"))
        if (element.nodeName != "method" || coverage.get("type") != "block, %")
          '${coverage.get("type").replace(", %", "")} ${coverage.get("value")}'
    ]));
  }

  /**
   * @param getValues returns the values to show for an element
   * @return an element and all named elements inside of it, which don't have a fixed order in the reports
   */
  static function describe(element:Xml, getValues:(Xml) -> Array<String>, indent:String = ""):Array<String>
  {
    var result:Array<String> = ['$indent${element.nodeName} ${element.get("name")}: ${getValues(element).join(", ")}'];
    var children:Array<Xml> = [for (child in element.elements()) if (child.exists("name")) child];
    children.sort((a, b) -> Reflect.compare(a.nodeName + a.get("name"), b.nodeName + b.get("name")));
    for (child in children)
    {
      result = result.concat(describe(child, getValues, '$indent-'));
    }
    return result;
  }

  public function testMissingCoverage()
  {
    var title:Int = consoleLines.indexOf("== missing coverage ==");
    Assert.same([
      '$MAIN_FILE:15: field unused not covered',
      '$MAIN_FILE:17: expression not covered',
      '$MAIN_FILE:21: type ReportUnused not covered',
      '$MAIN_FILE:23: field choose not covered',
      '$MAIN_FILE:25: branch not covered',
      '$MAIN_FILE:25: expression not covered',
      '$TOOLS_FILE:12: branch not covered'
    ], sorted(consoleLines.slice(title).filter(line -> line.startsWith("tests/"))));
  }

  public function testSummary()
  {
    var rows:Array<String> = tableRows();
    for (row in [
      "packages 2/2 (100%)",
      "types 2/3 (66.66%)",
      "fields 3/5 (60%)",
      "branches 6/10 (60%)",
      "expressions 12/15 (80%)",
      "files 2/2 (100%)",
      "lines 6/14 (42.85%)",
      "Overall: 70%"
    ])
    {
      Assert.contains(row, rows);
    }
  }

  public function testPackageSummary()
  {
    Assert.same([
      " | Files | Types | Fields | Branches | Expression | Lines | Overall",
      "issues.testcases.reports | 100% 1/1 | 50% 1/2 | 33.33% 1/3 | 0% 0/2 | 57.14% 4/7 | 33.33% 4/12 | 41.66%",
      "issues.testcases.reports.tools | 100% 1/1 | 100% 1/1 | 100% 2/2 | 75% 6/8 | 100% 8/8 | 100% 2/2 | 88.88%",
      "Total: | 100% 2/2 | 66.66% 2/3 | 60% 3/5 | 60% 6/10 | 80% 12/15 | 42.85% 6/14 | 70%"
    ], tableRows().filter(row -> row.split("|").length == 8 && !row.startsWith("Package ")));
  }

  public function testFileSummary()
  {
    Assert.same([
      " | Types | Fields | Branches | Expression | Lines | Overall",
      "ReportMain.hx | 50% 1/2 | 33.33% 1/3 | 0% 0/2 | 57.14% 4/7 | 33.33% 4/12 | 41.66%",
      "tools/ReportTools.hx | 100% 1/1 | 100% 2/2 | 75% 6/8 | 100% 8/8 | 100% 2/2 | 88.88%",
      "Sub-Total: [tests/issues/testcases/reports/] | 66.66% 2/3 | 60% 3/5 | 60% 6/10 | 80% 12/15 | 42.85% 6/14 | 70%",
      "Total: | 66.66% 2/3 | 60% 3/5 | 60% 6/10 | 80% 12/15 | 42.85% 6/14 | 70%"
    ], tableRows().filter(row -> row.split("|").length == 7 && !row.startsWith("FileName ")));
  }

  /**
   * @return console output without the spaces that align columns
   */
  function tableRows():Array<String>
  {
    return [for (line in consoleLines) line.split("|").map(cell -> ~/ +/g.replace(cell.trim(), " ")).join(" | ")];
  }

  static function sorted(values:Array<String>):Array<String>
  {
    values.sort(Reflect.compare);
    return values;
  }
}
