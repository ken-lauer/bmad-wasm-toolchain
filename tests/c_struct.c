#include <stddef.h>
typedef struct {double re, im;} pair;
typedef struct {void *p;} handle;
typedef struct {int a; double b; char c;} mixed;
pair c_conj(pair z) {pair r = {z.re, -z.im}; return r;}
handle c_advance(handle h, size_t n) {handle r = {(char*)h.p + n}; return r;}
double c_sum(mixed m, long k) {return m.a + m.b + m.c + k;}
mixed c_make(int a) {mixed m = {a, 2.5*a, 'A'}; return m;}
