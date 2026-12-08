#include "docpaths.h"
#include <QtGlobal>

QString DocPaths::home() const {
    return qEnvironmentVariableIsEmpty("RMSHELL_HOME") ? QString("/home/root/rmshell") : qEnvironmentVariable("RMSHELL_HOME");
}

QString DocPaths::rmdoc() const {
    return home() + "/rmdoc/rmdoc";
}
