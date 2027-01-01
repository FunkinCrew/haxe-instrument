#if (target.threaded || macro)
import sys.thread.Mutex;
import sys.thread.Tls;
#else
import instrument.dummy.DummyMutex as Mutex;
import instrument.dummy.DummyTls as Tls;
#end

using StringTools;
using instrument.profiler.LocationTools;
