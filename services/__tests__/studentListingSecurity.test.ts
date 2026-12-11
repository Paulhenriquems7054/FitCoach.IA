/**
 * 024.8.4 — listagem de alunos não usa IndexedDB como autorização.
 */

jest.mock('../companyStudentService', () => ({
  listCompanyStudents: jest.fn().mockResolvedValue([]),
}));

jest.mock('../databaseService', () => ({
  getStudentsByGymId: jest.fn().mockResolvedValue([
    { id: 'local-1', nome: 'Local Aluno', username: 'local' },
  ]),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn() },
}));

describe('getAllStudents — fallback IndexedDB', () => {
  beforeEach(() => {
    jest.resetModules();
    jest.clearAllMocks();
  });

  it('não usa IndexedDB quando cloud vazio (padrão)', async () => {
    const { getAllStudents } = await import('../studentManagementService');
    const { getStudentsByGymId } = await import('../databaseService');

    const result = await getAllStudents('company-x');
    expect(result).toEqual([]);
    expect(getStudentsByGymId).not.toHaveBeenCalled();
  });

  it('usa IndexedDB somente com allowLocalFallback explícito', async () => {
    const { getAllStudents } = await import('../studentManagementService');
    const { getStudentsByGymId } = await import('../databaseService');

    const result = await getAllStudents('default-gym', { allowLocalFallback: true });
    expect(getStudentsByGymId).toHaveBeenCalledWith('default-gym');
    expect(result.length).toBeGreaterThan(0);
  });
});