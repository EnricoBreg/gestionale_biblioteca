class LoansController < ApplicationController
  before_action :set_loan, only: :close
  before_action :load_choices, only: %i[ new create ]

  def index
    # Vengono mostrati prima i prestiti con data di scadenza più vicina
    @loans = Loan.open.includes(:member, book_copy: :book)
                  .search(params).order(:due_on)
    @members = Member.order(:last_name, :first_name)
    @books = Book.order(:title)
  end

  def new
    @loan = Loan.new(started_on: Date.current,
                    due_on: Date.current + Loan::LOAN_PERIOD,
                    book_copy_id: params[:book_copy_id])
  end

  def create
    @loan = Loan.new(loan_params)
    if @loan.save
      redirect_to loans_path, notice: "Prestito creato."
    else
      render :new, status: :unprocessable_content
    end

  # In caso di race-condition quando due operatori prestano la stessa copia nello stesso momento
  rescue ActiveRecord::RecordNotUnique
    @loan.errors.add(:book_copy, :already_lent)
    render :new, status: :unprocessable_content
  end

  def close
    if @loan.returned_on?
      redirect_back_or_to loans_path, alert: "Il prestito era già chiuso."
    elsif @loan.update(returned_on: Date.current)
      redirect_back_or_to loans_path, notice: "Copia restituita."
    else
      redirect_back_or_to loans_path, alert: @loan.errors.full_messages.to_sentence
    end
  end

  private

    def set_loan
      @loan = Loan.find(params.expect(:id))
    end

    def load_choices
      @book_copies = BookCopy.available.includes(:book).order(:inventory_code)
      @members = Member.active.order(:last_name, :first_name)
    end

    def loan_params
      params.expect(loan: [ :book_copy_id, :member_id, :started_on, :due_on ])
    end
end
