class ReportsController < ApplicationController
  def index
  end

  def on_loan
    @dir = %w[ asc desc ].include?(params[:dir]) ? params[:dir] : "asc"
    @loans = Loan.open.includes(:member, book_copy: :book).order(due_on: @dir, id: :asc).load
  end

  def available
    @books = Book.with_copies_count
                .preload(book_copies: :current_loan)
                .having("COUNT(book_copies.id) - COUNT(loans.id) > 0")
                .order(:title)
  end
end
