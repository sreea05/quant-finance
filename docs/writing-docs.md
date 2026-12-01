# Writing documentation

The API reference is generated from comments in the code:

| Language | Tool | Build | Output |
|----------|------|-------|--------|
| C++ | Doxygen | `just cpp-docs` | `cpp/docs/build/index.html` |
| Python | Sphinx | `just py-docs` | `python/docs/build/index.html` |

Both builds fail on warnings. CI builds them on every pull request and push to
`main` to check they still build. Nothing is published.

## C++ (Doxygen)

Comment every public symbol in its header: `///` for one line, `/** … */` for
more. **An undocumented public symbol fails the docs build.**

```cpp
/**
 * @brief Returns the intrinsic value of a call option, max(spot - strike, 0).
 * @ingroup qf_functions
 *
 * Longer explanation, if needed: method, conventions, units.
 *
 * @param spot   Spot price, in currency units.
 * @param strike Strike price, in the same units as @p spot.
 * @return       The intrinsic value, in the same units as @p spot.
 * @throws std::invalid_argument If @p spot or @p strike is not positive.
 */
double intrinsic_value(double spot, double strike);
```

The tags used in this repository:

| Tag | Use |
|-----|-----|
| `@brief` | One-sentence summary, shown in the index |
| `@param name` / `@return` | Each parameter / the return value |
| `@throws Type` | Each exception the function can throw |
| `@p name` | Refer to a parameter in the text |
| `@ref qf::name` | Link to another symbol |
| `@ingroup group` | Add the symbol to a group in the sidebar (see below) |
| `@note`, `@par Heading` | A highlighted note, a paragraph with its own heading |
| `@code{.cpp}` … `@endcode` | A code example |
| `@cond INTERNAL` … `@endcond` | Hide implementation details, as in `logger.hpp` |

For anything else, see the
[Doxygen command reference](https://www.doxygen.nl/manual/commands.html).

**Two things the build does not check.** A symbol is listed in the docs only
through its group or its namespace, and if it is in neither, it is left out
**without a warning**. So do both:

**Groups.** Put each public symbol in one of these groups with `@ingroup`:
`qf_classes`, `qf_functions` or `qf_types`. They are defined in
`cpp/docs/groups.dox`; add a `@defgroup` there for a new one.

**Namespaces.** Document a new namespace once, in the first header of its
area; an area has several headers, and only one needs it. Otherwise
it has no page, and its members are listed only in their groups:

```cpp
/// @brief Option pricing.
namespace qf::pricing
{
```

`qf::math` in `cpp/lib/inc/quant_finance/math/types.hpp` is an example.

## Python (Sphinx)

Docstrings use Sphinx's field lists (`:param:`, `:return:`, `:raises:`):

```python
def intrinsic_value(spot: float, strike: float) -> float:
    """Return the intrinsic value of a call option, ``max(spot - strike, 0)``.

    Longer explanation, if needed: method, conventions, units.

    :param spot: Spot price, in currency units.
    :param strike: Strike price, in the same units as *spot*.
    :return: The intrinsic value, in the same units as *spot*.
    :raises ValueError: If *spot* or *strike* is not positive.
    """
```

- **Types** come from the type hints, so `:type:` and `:rtype:` are not needed.
- **Code examples:** end the line before the example with `::`, then leave a
  blank line and indent the code. Without the blank line, Sphinx joins the code
  onto that line.
- **List every public name in `python/docs/api.rst`**, for example
  `.. autofunction:: quant_finance.pricing.intrinsic_value`. Sphinx documents
  only what is listed there, and does **not** warn about anything missing.
