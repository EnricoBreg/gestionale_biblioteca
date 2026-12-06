require "test_helper"

class LoanTest < ActiveSupport::TestCase
  setup do
    @book = books(:one)
    @book_copy = book_copies(:one)
    @member = members(:one)
  end

  test "data inizio deve essere presente" do
    loan = Loan.new(book_copy: @book_copy, member: @member, due_on: Date.current)
    assert_not loan.valid?
    # Riga lasciata per conoscenza, in caso dovesse servire in futuro
    # puts loan.errors.details.inspect
    assert loan.errors.added?(:started_on, :blank)
  end

  test "data scadenza deve essere presente" do
    loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current)
    assert_not loan.valid?
    assert loan.errors.added?(:due_on, :blank)
  end

  test "lettore deve essere presente" do
    loan = Loan.new(book_copy: @book_copy, started_on: Date.current, due_on: Date.current + 30)
    assert_not loan.valid?
    assert loan.errors.added?(:member, :blank)
  end

  test "copia del libro deve essere presente" do
    loan = Loan.new(member: @member, started_on: Date.current, due_on: Date.current)
    assert_not loan.valid?
    assert loan.errors.added?(:book_copy, :blank)
  end

  test "data scadenza non precedente a data inizio prestito" do
    loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current - 1)
    assert_not loan.valid?
    assert loan.errors.added?(:due_on, :cannot_precede_started_on)
  end

  test "data scadenza uguale a data inizio prestito" do
    loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current)
    assert loan.valid?
    assert_not loan.errors.added?(:due_on, :cannot_precede_started_on)
  end

  test "data restituzione non precedente a data inizio" do
    loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30, returned_on: Date.current - 1)
    assert_not loan.valid?
    assert loan.errors.added?(:returned_on, :cannot_precede_started_on)
  end

  test "data restituzione uguale a data inizio prestito" do
    loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30, returned_on: Date.current)
    assert loan.valid?
    assert_not loan.errors.added?(:returned_on, :cannot_precede_started_on)
  end

  test "il lettore deve essere attivo al momento del prestito" do
    @member.update!(active: false) # aggiornamento del flag prima della creazione del prestito
    loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)
    assert_not loan.valid?
    assert loan.errors.added?(:member, :inactive)
  end

  test "dopo la restituzione la copia può essere prestata di nuovo" do
    first_loan = Loan.create!(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)
    first_loan.update!(returned_on: Date.current)

    second_loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)
    assert second_loan.valid?
  end

  test "una copia non può avere due prestiti in corso" do
    Loan.create!(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)
    second_loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)

    assert_not second_loan.valid?
    assert second_loan.errors.of_kind?(:book_copy, :taken)
  end

  test "una copia non può avere due prestiti in corso (validazioni saltate)" do
    Loan.create!(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)
    second_loan = Loan.new(book_copy: @book_copy, member: @member, started_on: Date.current, due_on: Date.current + 30)

    assert_raises(ActiveRecord::RecordNotUnique) do
      second_loan.save(validate: false)
    end
  end

  test "for_member: include solo prestiti di uno specifico lettore" do
    loans = Loan.for_member(members(:two).id)
    assert_includes loans, loans(:two)
    assert_includes loans, loans(:overdue)
    assert_not_includes loans, loans(:three)
    assert_not_includes loans, loans(:one)
  end

  test "for_book: include solo copie di un libro specifico" do
    loans = Loan.for_book(books(:two).id)
    assert_includes loans, loans(:two)
    assert_includes loans, loans(:three)
    assert_not_includes loans, loans(:one)
    assert_not_includes loans, loans(:overdue)
  end

  test "search con filtri vuoti mostra tutto" do
    assert_equal Loan.count, Loan.search({ member_id: nil, book_id: nil }).count
  end

  test "search con due filtri" do
    loans = Loan.search({ member_id: members(:two).id, book_id: books(:two).id })
    assert_includes loans, loans(:two)
    assert_not_includes loans, loans(:three)
    assert_not_includes loans, loans(:overdue)
  end

  test "due_in_three_days: include solo prestiti in scadenza in tre giorni" do
    member = members(:one)

    book = Book.new(title: "Intervista con la storia", author: "Orianna Fallaci", publication_year: 1974, isbn: "978-8817027366", category: "Saggio")

    book_copy_1 = BookCopy.new(book: book, inventory_code: SecureRandom.alphanumeric(10), location: "Scaffale 10")
    book_copy_2 = BookCopy.new(book: book, inventory_code: SecureRandom.alphanumeric(10), location: "Scaffale 10")
    book_copy_3 = BookCopy.new(book: book, inventory_code: SecureRandom.alphanumeric(10), location: "Scaffale 10")
    book_copy_4 = BookCopy.new(book: book, inventory_code: SecureRandom.alphanumeric(10), location: "Scaffale 10")
    book_copy_5 = BookCopy.new(book: book, inventory_code: SecureRandom.alphanumeric(10), location: "Scaffale 10")

    loan_1 = Loan.new(book_copy: book_copy_1, member: member, started_on: Date.current - 25, due_on: Date.current + 2)
    loan_2 = Loan.new(book_copy: book_copy_2, member: member, started_on: Date.current - 25, due_on: Date.current + 1)
    loan_3 = Loan.new(book_copy: book_copy_3, member: member, started_on: Date.current - 25, due_on: Date.current + 3)
    loan_4 = Loan.new(book_copy: book_copy_4, member: member, started_on: Date.current - 25, due_on: Date.current + 4)
    loan_5 = Loan.new(book_copy: book_copy_5, member: member, started_on: Date.current - 25, due_on: Date.current + 2, returned_on: Date.current - 1)
    loan_6 = Loan.new(book_copy: book_copy_5, member: member, started_on: Date.current - 25, due_on: Date.current - 1)

    assert loan_1.due_in_three_days?
    assert loan_2.due_in_three_days?
    assert loan_3.due_in_three_days?
    assert_not loan_4.due_in_three_days?
    assert_not loan_5.due_in_three_days?
    assert_not loan_6.due_in_three_days?
  end
end
