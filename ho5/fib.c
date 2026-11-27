#include <stdio.h>

#define GROUPS 6
#define RADIX 10000U

static unsigned int previous[GROUPS];
static unsigned int current[GROUPS] = {1};

static int read_n(void)
{
    int ch, digits = 0, n = 0;

    while ((ch = getchar()) != '\n' && ch != '\r' && ch != EOF) {
        if (ch < '0' || ch > '9' || digits == 3)
            return 0;
        n = n * 10 + (ch - '0');
        ++digits;
    }
    return n >= 1 && n <= 100 ? n : 0;
}

/* Update the pair to F(n-1), F(n). Each group holds four digits. */
static void fib(unsigned int n)
{
    int group;
    unsigned int carry = 0;
    unsigned int old_current, sum;

    if (n == 1)
        return;

    fib(n - 1);
    for (group = 0; group < GROUPS; ++group) {
        old_current = current[group];
        sum = previous[group] + old_current + carry;
        carry = 0;
        if (sum >= RADIX) {
            sum -= RADIX;
            carry = 1;
        }
        previous[group] = old_current;
        current[group] = sum;
    }
}

static void print_result(void)
{
    int group = GROUPS - 1;

    while (group > 0 && current[group] == 0)
        --group;

    printf("%u", current[group]);
    while (group > 0) {
        --group;
        printf("%04u", current[group]);
    }
    putchar('\n');
}

int main(void)
{
    int n;

    puts("Enter n (1-100):");
    n = read_n();
    if (n == 0) {
        puts("Invalid input!");
        return 1;
    }

    fib((unsigned int)n);
    print_result();
    return 0;
}
