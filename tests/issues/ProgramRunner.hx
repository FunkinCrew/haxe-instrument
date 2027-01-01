package issues;

import haxe.PosInfos;
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
import utest.Assert;

/**
 * compiles and runs the small programs in `issues.testcases`
 */
class ProgramRunner
{
  public static inline final PACKAGE:String = "issues.testcases";
  public static inline final OUTPUT_FOLDER:String = "out/known-issues";

  /**
   * runs a program with the interpreter
   *
   * @param testcase name of the program's main class
   * @param params additional compiler parameters
   */
  public static function run(testcase:String, params:Array<String>):ProgramResult
  {
    return compile(params.concat(["-main", '$PACKAGE.$testcase', "--interp"]));
  }

  /**
   * calls the compiler with access to the library and all tests
   */
  public static function compile(params:Array<String>):ProgramResult
  {
    return execute(["npx", "haxe", "-cp", "src", "-cp", "tests", "-D", "instrument-quiet"].concat(params));
  }

  /**
   * @return exit code and everything that was written to stdout and stderr
   */
  public static function execute(command:Array<String>):ProgramResult
  {
    var process:Process = new Process(command.map(quote).join(" ") + " 2>&1");
    var output:String = process.stdout.readAll().toString().replace("\r", "");
    var exitCode:Null<Int> = process.exitCode();
    process.close();
    return {
      exitCode: exitCode ?? -1,
      output: output,
      lines: [for (line in output.split("\n")) if (line.trim().length > 0) line]
    };
  }

  /**
   * @param mode `coverage` or `profiling`
   * @param name start of the names of all types and packages to instrument, other types stay as they are
   */
  public static function instrument(mode:String, name:String):Array<String>
  {
    return ["--macro", 'instrument.Instrumentation.$mode([\'$PACKAGE.$name\'],[\'tests\'],[])'];
  }

  /**
   * @return items without any coverage in the last report of a program, e.g. `12: branch not covered`
   */
  public static function getMissingCoverage(testcase:String, ?pos:PosInfos):Array<String>
  {
    var result:ProgramResult = run(testcase, instrument("coverage", testcase).concat(["-D", "coverage-console-missing-reporter"]));
    return findMissingCoverage(result, testcase, pos);
  }

  /**
   * programs create another report if instrumented code runs after the end of `main`, the last one is complete
   */
  public static function findMissingCoverage(result:ProgramResult, testcase:String, ?pos:PosInfos):Array<String>
  {
    var title:Int = result.lines.lastIndexOf("== missing coverage ==");
    Assert.isTrue(title >= 0, result.output, pos);
    var prefix:String = '${sourceFile(testcase)}:';
    return [for (line in result.lines.slice(title)) if (line.startsWith(prefix)) line.substr(prefix.length)];
  }

  /**
   * runs a program with a file based reporter
   *
   * @param define name of the reporter's define
   * @return content of the report file
   */
  public static function getReport(testcase:String, mode:String, define:String, ?pos:PosInfos):String
  {
    var fileName:String = '$OUTPUT_FOLDER/$testcase.$define';
    if (FileSystem.exists(fileName))
    {
      FileSystem.deleteFile(fileName);
    }
    var result:ProgramResult = run(testcase, instrument(mode, testcase).concat(["-D", '$define=$fileName']));
    Assert.equals(0, result.exitCode, result.output, pos);
    return File.getContent(fileName);
  }

  /**
   * @param marker text of a comment at the end of the line
   * @return line number of a marked line in a program's source file
   */
  public static function lineOf(testcase:String, marker:String):Int
  {
    var lines:Array<String> = File.getContent(sourceFile(testcase)).split("\n");
    for (index => line in lines)
    {
      if (line.rtrim().endsWith('// $marker'))
      {
        return index + 1;
      }
    }
    throw 'no line marked with "$marker" in $testcase';
  }

  static function sourceFile(testcase:String):String
  {
    return 'tests/issues/testcases/$testcase.hx';
  }

  static function quote(param:String):String
  {
    return ~/^[\w.\/:=-]+$/.match(param) ? param : '"$param"';
  }
}

typedef ProgramResult =
{
  var exitCode:Int;
  var output:String;
  var lines:Array<String>;
}
