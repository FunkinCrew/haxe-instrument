package instrument.profiler;

import haxe.display.Position.Location;
import haxe.macro.Expr;
import haxe.macro.PositionTools;

class LocationTools
{
  #if macro
  public static function posToString(pos:Position):String
  {
    return locationToString(PositionTools.toLocation(pos));
  }

  public static function locationToString(location:Location):String
  {
    return '${location.file}:${location.range.start.line}';
  }
  #end

  /**
   * returns the file part of a "file:line" location string.
   * the file itself can contain colons, e.g. after the drive letter of a Windows path
   */
  public static function locationFileName(location:String):String
  {
    return location.substring(0, location.lastIndexOf(":"));
  }
}
