package issues.testcases;

import issues.testcases.MacroTools.print;
import issues.testcases.MacroTools;

using issues.testcases.MacroTools;

class MacroArguments
{
  static function main()
  {
    var count:Int = 1;
    var limit:Int = 2;
    trace(MacroTools.print(count == limit));
    trace(print(count > 0 ? "some" : "none"));
    trace(MacroTools.print({
      var seen:Int = 3;
      if (count == seen) return;
      () -> limit;
    }));
    trace(count.printLast(limit ?? 3));
    trace(MacroTools.negate(count == limit && limit > 0));
    trace(identity(count == limit), count.add(limit > 1 ? 10 : 20)); // never false
  }

  static function identity<T>(value:T):T
  {
    return value;
  }
}
