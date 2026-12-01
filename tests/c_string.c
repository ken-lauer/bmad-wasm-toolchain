#include <stdio.h>
#include <string.h>
int f_count(const char* s, int n);
void f_show(const char* s);
int c_strlen(const char* s) {return (int) strlen(s);}
void c_fill(char* buf, int n) {snprintf(buf, n, "from C");}
int c_call_f(void) {f_show("C calls Fortran"); return f_count("abcabc", 6);}
