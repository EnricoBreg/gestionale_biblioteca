require "test_helper"

class BookCopyTest < ActiveSupport::TestCase
  setup do
    @book = books(:one)
    @book_copy = book_copies(:one)
    @member = members(:one)
  end

  test "normalizzazione codice inventario" do
    not_valid_inventory_code = " FASX sds"
    valid_inventory_code = "FASXSDS"
    @book_copy.inventory_code = not_valid_inventory_code
    assert_equal valid_inventory_code, @book_copy.inventory_code
  end

  test "normalizzazione collocazione della copia" do
    not_valid_location = " Collocazione 1 "
    valid_location = "Collocazione 1"
    @book_copy.location = not_valid_location
    assert_equal valid_location, @book_copy.location
  end

  test "libro non può essere vuoto" do
    book_copy = BookCopy.new(inventory_code: "FASFRAWE", location: "Location 1")
    assert_not book_copy.valid?
    assert book_copy.errors.added?(:book, :blank)
  end

  test "eliminazione di un copia con prestiti (anche chiusi) viene bloccata" do
    Loan.create!(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)
    assert_no_difference("BookCopy.count") { @book_copy.destroy }
    assert @book_copy.errors.of_kind?(:base, "restrict_dependent_destroy.has_many".to_sym)
  end

  test "current_loan mostra il prestito in corso per la copia" do
    book_copy = book_copies(:two)
    assert_equal loans(:two), book_copy.current_loan
    assert_nil book_copies(:one).current_loan
  end

  test "available: copia con prestito aperto non compare" do
    assert_not_includes BookCopy.available, book_copies(:two)
  end

  test "available: copia con soli prestiti chiusi compare" do
    assert_includes BookCopy.available, book_copies(:one)
  end

  test "available: copia mai prestata compare" do
    assert_includes BookCopy.available, book_copies(:no_lent)
  end

  test "unavailable: copia con prestito aperto compare" do
    assert_includes BookCopy.unavailable, book_copies(:two)
  end

  test "unavailable: con soli prestiti chiusi" do
    assert_not_includes BookCopy.unavailable, book_copies(:one)
  end

  test "unavailable: con copia mai prestata" do
    assert_not_includes BookCopy.unavailable, book_copies(:no_lent)
  end
end
