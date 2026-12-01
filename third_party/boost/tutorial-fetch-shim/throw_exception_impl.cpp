// Backing definition for the non-template boost::throw_exception overloads.
//
// The tutorial links igl_copyleft_cgal.obj code that references
//   boost::throw_exception(std::exception const&, boost::source_location const&)
// but no Boost library in this build provides that non-template symbol: the
// headers declare it only under BOOST_NO_EXCEPTIONS ("user defined") or as a
// template whose instantiation carries a mangled template marker. Adding the
// natural implementations satisfies the reference; it does not interfere with
// the template overloads in boost/throw_exception.hpp, whose instantiations
// are distinct symbols.

#include <boost/config.hpp>
#include <boost/assert/source_location.hpp>
#include <exception>

namespace boost {

BOOST_NORETURN void throw_exception(std::exception const& e) {
    throw e;
}

BOOST_NORETURN void throw_exception(std::exception const& e, boost::source_location const&) {
    throw e;
}

} // namespace boost
