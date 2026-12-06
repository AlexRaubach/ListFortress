require 'test_helper'

class PaginationTest < ActiveSupport::TestCase
  test 'bootstrap renderer draws page links for a multi-page collection' do
    collection = WillPaginate::Collection.create(2, 10, 45) { |pager| pager.replace([]) }
    html = TournamentsController.render(
      inline: '<%= will_paginate collection, renderer: WillPaginate::ActionView::BootstrapLinkRenderer, ' \
              "list_classes: %w(pagination justify-content-center), params: { controller: 'tournaments', action: 'index' } %>",
      locals: { collection: collection }
    )

    assert_includes html, '<ul class="pagination" role="group">'
    assert_includes html, '<li class="page-item active"><span class="page-link">2</span></li>'
    assert_match %r{<a class="page-link" rel="prev" href="/tournaments\?page=1">1</a>}, html
    assert_match %r{<li class="next page-item"><a class="page-link" rel="next" href="/tournaments\?page=3">}, html
  end
end
